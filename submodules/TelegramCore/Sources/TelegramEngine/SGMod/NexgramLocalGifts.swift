import Foundation
import Postbox
import SwiftSignalKit

// These are local viewing records, never Telegram ownership or SavedStarGift IDs.
// This namespace is separate from the existing deleted-messages list (1000).
private let nexgramLocalGiftsCollectionId: Int32 = 1001
private let nexgramLocalGiftsLimit = 256
private let nexgramLocalPinnedGiftsLimit = 6

/// Accept a bare slug or an exact HTTPS t.me/nft/<slug> link; never open a URL.
/// Restricting to ASCII here prevents visually deceptive or path-like identifiers.
public func nexgramLocalGiftSlug(from input: String) -> String? {
    let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty, trimmed.utf8.count <= 256 else { return nil }
    let slug: String
    if trimmed.contains("://") || trimmed.lowercased().hasPrefix("t.me/") {
        let link = trimmed.contains("://") ? trimmed : "https://" + trimmed
        guard let url = URLComponents(string: link),
              url.scheme?.lowercased() == "https",
              url.host?.lowercased() == "t.me",
              url.user == nil, url.password == nil, url.port == nil,
              url.query == nil, url.fragment == nil else {
            return nil
        }
        let pieces = url.percentEncodedPath.split(separator: "/", omittingEmptySubsequences: false)
        guard pieces.count == 3, pieces[0].isEmpty, pieces[1] == "nft" else { return nil }
        slug = String(pieces[2])
    } else {
        slug = trimmed
    }
    guard slug.utf8.count >= 3, slug.utf8.count <= 128 else { return nil }
    let valid = slug.utf8.allSatisfy { byte in
        (byte >= 65 && byte <= 90) || (byte >= 97 && byte <= 122)
            || (byte >= 48 && byte <= 57) || byte == 45
    }
    guard valid, let hyphen = slug.lastIndex(of: "-"), hyphen != slug.startIndex else { return nil }
    let suffix = slug[slug.index(after: hyphen)...]
    guard !suffix.isEmpty, suffix.utf8.allSatisfy({ $0 >= 48 && $0 <= 57 }) else { return nil }
    return slug
}

public struct NexgramLocalGift: Codable, Equatable {
    /// Metadata and documents from Telegram; owner data is not the viewer's ownership.
    public let gift: StarGift.UniqueGift
    public let addedAt: Int32
    /// Display order on this device only; unrelated to Telegram's pinned gifts.
    public let pinned: Bool
    public let visibleInProfile: Bool

    public init(gift: StarGift.UniqueGift, addedAt: Int32, pinned: Bool = false, visibleInProfile: Bool = true) {
        self.gift = gift
        self.addedAt = addedAt
        self.pinned = pinned
        self.visibleInProfile = visibleInProfile
    }

    private enum CodingKeys: String, CodingKey { case gift, addedAt, pinned, visibleInProfile }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.gift = try container.decode(StarGift.UniqueGift.self, forKey: .gift)
        self.addedAt = try container.decode(Int32.self, forKey: .addedAt)
        self.pinned = try container.decodeIfPresent(Bool.self, forKey: .pinned) ?? false
        self.visibleInProfile = try container.decodeIfPresent(Bool.self, forKey: .visibleInProfile) ?? true
    }
}

public enum NexgramLocalGiftSaveResult {
    case saved
    case invalidOrMismatchedSlug
    case collectionFull
    case fetchFailed
    case encodingFailed
}

private func nexgramLocalGiftKey(_ slug: String) -> MemoryBuffer {
    return MemoryBuffer(data: Data(slug.lowercased().utf8))
}

/// Saves an already fetched gift only if it exactly corresponds to the request.
/// Upsert is atomic within the account's Postbox, with no automatic eviction.
/// This performs no request and no server-side ownership, transfer or status action.
public func nexgramSaveLocalGift(account: Account, requestedSlug: String, gift: StarGift.UniqueGift) -> Signal<NexgramLocalGiftSaveResult, NoError> {
    guard let requested = nexgramLocalGiftSlug(from: requestedSlug),
          let actual = nexgramLocalGiftSlug(from: gift.slug),
          requested.lowercased() == actual.lowercased() else {
        return .single(.invalidOrMismatchedSlug)
    }
    let key = nexgramLocalGiftKey(actual)
    return account.postbox.transaction { transaction -> NexgramLocalGiftSaveResult in
        let existing = transaction.getOrderedItemListItem(collectionId: nexgramLocalGiftsCollectionId, itemId: key)
        if existing == nil && transaction.getOrderedListItemIds(collectionId: nexgramLocalGiftsCollectionId).count >= nexgramLocalGiftsLimit {
            return .collectionFull
        }
        let previous = existing?.contents.get(NexgramLocalGift.self)
        let entry = NexgramLocalGift(
            gift: gift,
            addedAt: previous?.addedAt ?? Int32(clamping: Int(Date().timeIntervalSince1970)),
            pinned: previous?.pinned ?? false,
            visibleInProfile: previous?.visibleInProfile ?? true
        )
        guard let contents = CodableEntry(entry) else { return .encodingFailed }
        transaction.addOrMoveToFirstPositionOrderedItemListItem(collectionId: nexgramLocalGiftsCollectionId, item: OrderedItemListEntry(id: key, contents: contents), removeTailIfCountExceeds: nil)
        return .saved
    }
}

/// Retrieves the exact requested public instance and stores a local viewing record.
/// A failed fetch or a returned mismatching slug never creates a replacement record.
/// Fetching normally contacts Telegram and may populate Telegram's local cache.
public func nexgramFetchAndSaveLocalGift(account: Account, input: String) -> Signal<NexgramLocalGiftSaveResult, NoError> {
    guard let slug = nexgramLocalGiftSlug(from: input) else {
        return .single(.invalidOrMismatchedSlug)
    }
    return _internal_getUniqueStarGift(account: account, slug: slug)
    |> map(Optional.init)
    |> `catch` { _ -> Signal<StarGift.UniqueGift?, NoError> in
        return .single(nil)
    }
    |> mapToSignal { gift -> Signal<NexgramLocalGiftSaveResult, NoError> in
        guard let gift else { return .single(.fetchFailed) }
        return nexgramSaveLocalGift(account: account, requestedSlug: slug, gift: gift)
    }
}

public func nexgramLocalGifts(account: Account) -> Signal<[NexgramLocalGift], NoError> {
    let key: PostboxViewKey = .orderedItemList(id: nexgramLocalGiftsCollectionId)
    return account.postbox.combinedView(keys: [key])
    |> map { views -> [NexgramLocalGift] in
        guard let view = views.views[key] as? OrderedItemListView else { return [] }
        let items = view.items.compactMap { $0.contents.get(NexgramLocalGift.self) }
        // Stable order within each group follows the existing Postbox order.
        return items.filter { $0.pinned } + items.filter { !$0.pinned }
    }
    |> distinctUntilChanged
}

/// Changes only the local display order. Never calls Telegram pin APIs.
/// Returns false if the record is absent, malformed, or could not be encoded.
public func nexgramSetLocalGiftPinned(account: Account, slug: String, pinned: Bool) -> Signal<Bool, NoError> {
    guard let valid = nexgramLocalGiftSlug(from: slug) else { return .single(false) }
    let key = nexgramLocalGiftKey(valid)
    return account.postbox.transaction { transaction -> Bool in
        guard let entry = transaction.getOrderedItemListItem(collectionId: nexgramLocalGiftsCollectionId, itemId: key),
              let previous = entry.contents.get(NexgramLocalGift.self) else {
            return false
        }
        if pinned && !previous.pinned {
            let pinnedCount = transaction.getOrderedListItemIds(collectionId: nexgramLocalGiftsCollectionId).reduce(into: 0) { count, itemId in
                if let record = transaction.getOrderedItemListItem(collectionId: nexgramLocalGiftsCollectionId, itemId: itemId)?.contents.get(NexgramLocalGift.self), record.pinned {
                    count += 1
                }
            }
            guard pinnedCount < nexgramLocalPinnedGiftsLimit else { return false }
        }
        guard let contents = CodableEntry(NexgramLocalGift(gift: previous.gift, addedAt: previous.addedAt, pinned: pinned, visibleInProfile: previous.visibleInProfile)) else { return false }
        transaction.updateOrderedItemListItem(collectionId: nexgramLocalGiftsCollectionId, itemId: key, item: contents)
        return true
    }
}

/// Changes local profile visibility without touching server ownership or pin state.
public func nexgramSetLocalGiftVisible(account: Account, slug: String, visible: Bool) -> Signal<Bool, NoError> {
    guard let valid = nexgramLocalGiftSlug(from: slug) else { return .single(false) }
    let key = nexgramLocalGiftKey(valid)
    return account.postbox.transaction { transaction -> Bool in
        guard let entry = transaction.getOrderedItemListItem(collectionId: nexgramLocalGiftsCollectionId, itemId: key),
              let previous = entry.contents.get(NexgramLocalGift.self),
              let contents = CodableEntry(NexgramLocalGift(gift: previous.gift, addedAt: previous.addedAt, pinned: previous.pinned, visibleInProfile: visible)) else { return false }
        transaction.updateOrderedItemListItem(collectionId: nexgramLocalGiftsCollectionId, itemId: key, item: contents)
        return true
    }
}

/// Removes only this local viewing record; does not delete any Telegram gift.
public func nexgramRemoveLocalGift(account: Account, slug: String) -> Signal<Never, NoError> {
    guard let valid = nexgramLocalGiftSlug(from: slug) else { return .complete() }
    return account.postbox.transaction { transaction -> Void in
        transaction.removeOrderedItemListItem(collectionId: nexgramLocalGiftsCollectionId, itemId: nexgramLocalGiftKey(valid))
    }
    |> ignoreValues
}

/// Clears only local gift records of this account, not server gifts or cached media.
public func nexgramClearLocalGifts(account: Account) -> Signal<Never, NoError> {
    return account.postbox.transaction { transaction -> Void in
        transaction.replaceOrderedItemListItems(collectionId: nexgramLocalGiftsCollectionId, items: [])
    }
    |> ignoreValues
}
