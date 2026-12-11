import Foundation
import Postbox
import SwiftSignalKit
import SGSimpleSettings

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
    if trimmed.lowercased().hasPrefix("tg://") {
        guard let url = URLComponents(string: trimmed), url.scheme?.lowercased() == "tg",
              url.host?.lowercased() == "nft", url.user == nil, url.password == nil,
              url.port == nil, url.path.isEmpty, url.fragment == nil,
              let query = url.queryItems, query.count == 1, query[0].name == "slug",
              let value = query[0].value else { return nil }
        slug = value
    } else if trimmed.contains("://") || trimmed.lowercased().hasPrefix("t.me/") {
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
    /// Metadata was saved, but media could not yet be kept for offline use.
    case savedWithoutOfflineMedia
}

// Transactions serialize migration and every update per account. The versioned
// settings envelope is authoritative after the first successful write; legacy
// Postbox entries are deliberately retained as a recovery backup.
private struct NexgramLocalGiftStore: Codable {
    let version: Int
    var records: [NexgramLocalGift]
}

private func nexgramWriteLocalGiftStore(accountId: Int64, records: [NexgramLocalGift]) -> Bool {
    let store = NexgramLocalGiftStore(version: 1, records: records)
    guard let data = try? JSONEncoder().encode(store),
          let verified = try? JSONDecoder().decode(NexgramLocalGiftStore.self, from: data),
          verified.version == 1, verified.records == records else { return false }
    return SGSimpleSettings.shared.setNexgramLocalGiftsData(data, accountId: accountId)
}

private func nexgramReadLocalGiftStore(transaction: Transaction, accountId: Int64) -> [NexgramLocalGift]? {
    if let data = SGSimpleSettings.shared.nexgramLocalGiftsData(accountId: accountId) {
        guard let store = try? JSONDecoder().decode(NexgramLocalGiftStore.self, from: data), store.version == 1 else { return nil }
        var seen = Set<String>()
        for record in store.records {
            guard let slug = nexgramLocalGiftSlug(from: record.gift.slug), seen.insert(slug.lowercased()).inserted else { return nil }
        }
        return store.records
    }
    let entries = transaction.getOrderedListItems(collectionId: nexgramLocalGiftsCollectionId)
    guard entries.count == transaction.getOrderedListItemIds(collectionId: nexgramLocalGiftsCollectionId).count else { return nil }
    var records: [NexgramLocalGift] = []
    var slugs = Set<String>()
    for entry in entries {
        // A malformed record is never silently skipped or overwritten.
        guard let record = entry.contents.get(NexgramLocalGift.self),
              let slug = nexgramLocalGiftSlug(from: record.gift.slug),
              slugs.insert(slug.lowercased()).inserted else { return nil }
        records.append(record)
    }
    guard nexgramWriteLocalGiftStore(accountId: accountId, records: records) else { return nil }
    return records
}

// Used by the offline-media worker to avoid recreating backups after removal.
func nexgramLocalGiftIsStillSaved(account: Account, slug: String) -> Bool {
    guard let data = SGSimpleSettings.shared.nexgramLocalGiftsData(accountId: account.peerId.toInt64()),
          let store = try? JSONDecoder().decode(NexgramLocalGiftStore.self, from: data), store.version == 1 else { return false }
    return store.records.contains { $0.gift.slug.lowercased() == slug.lowercased() }
}

/// Saves the exact requested instance without invoking a server mutation.
public func nexgramSaveLocalGift(account: Account, requestedSlug: String, gift: StarGift.UniqueGift) -> Signal<NexgramLocalGiftSaveResult, NoError> {
    guard let requested = nexgramLocalGiftSlug(from: requestedSlug),
          let actual = nexgramLocalGiftSlug(from: gift.slug),
          requested.lowercased() == actual.lowercased() else { return .single(.invalidOrMismatchedSlug) }
    return account.postbox.transaction { transaction -> NexgramLocalGiftSaveResult in
        let accountId = account.peerId.toInt64()
        guard var records = nexgramReadLocalGiftStore(transaction: transaction, accountId: accountId) else { return .encodingFailed }
        let index = records.firstIndex(where: { $0.gift.slug.lowercased() == actual.lowercased() })
        guard index != nil || records.count < nexgramLocalGiftsLimit else { return .collectionFull }
        let previous = index.map { records.remove(at: $0) }
        records.insert(NexgramLocalGift(gift: gift, addedAt: previous?.addedAt ?? Int32(clamping: Int(Date().timeIntervalSince1970)), pinned: previous?.pinned ?? false, visibleInProfile: previous?.visibleInProfile ?? true), at: 0)
        return nexgramWriteLocalGiftStore(accountId: accountId, records: records) ? .saved : .encodingFailed
    }
    |> mapToSignal { result -> Signal<NexgramLocalGiftSaveResult, NoError> in
        guard case .saved = result else { return .single(result) }
        return nexgramPrepareOfflineGiftMedia(account: account, gift: gift)
        |> map { $0 ? .saved : .savedWithoutOfflineMedia }
    }
}

/// Read exact collectible instances already in this account's collection or cached
/// chat messages. No network access, and no attributes or ownership are invented.
/// Chat-list histories can be incomplete; absence from this list is not proof that
/// the gift does not exist.
public func nexgramLocallyKnownUniqueGifts(account: Account) -> Signal<[StarGift.UniqueGift], NoError> {
    return account.postbox.transaction { transaction -> [StarGift.UniqueGift] in
        var gifts: [StarGift.UniqueGift] = []
        var seen = Set<String>()
        func add(_ gift: StarGift.UniqueGift) {
            guard let slug = nexgramLocalGiftSlug(from: gift.slug), seen.insert(slug.lowercased()).inserted else { return }
            gifts.append(gift)
        }
        if let local = nexgramReadLocalGiftStore(transaction: transaction, accountId: account.peerId.toInt64()) {
            for record in local { add(record.gift) }
        }
        var peers = Set(transaction.chatListGetAllPeerIds())
        peers.insert(account.peerId)
        for peerId in peers {
            transaction.withAllMessages(peerId: peerId, namespace: nil, reversed: true, { message in
                for media in message.media {
                    guard let action = media as? TelegramMediaAction else { continue }
                    if case let .starGiftUnique(gift, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _) = action.action,
                       case let .unique(uniqueGift) = gift {
                        add(uniqueGift)
                    }
                }
                return true
            })
        }
        return gifts
    }
}

/// Prefer an exact local instance; otherwise fetch this one public slug from Telegram.
public func nexgramFetchAndSaveLocalGift(account: Account, input: String) -> Signal<NexgramLocalGiftSaveResult, NoError> {
    guard let slug = nexgramLocalGiftSlug(from: input) else {
        return .single(.invalidOrMismatchedSlug)
    }
    return nexgramLocallyKnownUniqueGifts(account: account)
    |> mapToSignal { gifts -> Signal<NexgramLocalGiftSaveResult, NoError> in
        if let gift = gifts.first(where: { $0.slug.lowercased() == slug.lowercased() }) {
            return nexgramSaveLocalGift(account: account, requestedSlug: slug, gift: gift)
        }
        return _internal_getUniqueStarGift(account: account, slug: slug)
        |> map(Optional.init)
        |> `catch` { _ -> Signal<StarGift.UniqueGift?, NoError> in .single(nil) }
        |> timeout(20.0, queue: Queue.mainQueue(), alternate: .single(nil))
        |> mapToSignal { gift -> Signal<NexgramLocalGiftSaveResult, NoError> in
            guard let gift else { return .single(.fetchFailed) }
            return nexgramSaveLocalGift(account: account, requestedSlug: slug, gift: gift)
        }
    }
}

public func nexgramLocalGifts(account: Account) -> Signal<[NexgramLocalGift], NoError> {
    return Signal { subscriber in
        let disposable = MetaDisposable()
        let accountId = account.peerId.toInt64()
        let refresh: () -> Void = {
            disposable.set((account.postbox.transaction { transaction -> [NexgramLocalGift] in
                if let records = nexgramReadLocalGiftStore(transaction: transaction, accountId: accountId) {
                    return records.filter { $0.pinned } + records.filter { !$0.pinned }
                }
                // Migration failure leaves the old records readable, never deleted.
                let old = transaction.getOrderedListItems(collectionId: nexgramLocalGiftsCollectionId).compactMap { $0.contents.get(NexgramLocalGift.self) }
                return old.filter { $0.pinned } + old.filter { !$0.pinned }
            }).start(next: { records in
                for record in records {
                    nexgramRestoreOfflineGiftMedia(account: account, gift: record.gift)
                    nexgramScheduleOfflineGiftBackfill(account: account, gift: record.gift)
                }
                subscriber.putNext(records)
            }))
        }
        let observer = NotificationCenter.default.addObserver(forName: SGSimpleSettings.nexgramLocalGiftsChanged, object: nil, queue: nil) { notification in
            if (notification.object as? NSNumber)?.int64Value == accountId { refresh() }
        }
        refresh()
        return ActionDisposable {
            NotificationCenter.default.removeObserver(observer)
            disposable.dispose()
        }
    } |> distinctUntilChanged
}

/// All changes are serialized with migration through this account's Postbox.
public func nexgramSetLocalGiftPinned(account: Account, slug: String, pinned: Bool) -> Signal<Bool, NoError> {
    guard let valid = nexgramLocalGiftSlug(from: slug) else { return .single(false) }
    return account.postbox.transaction { transaction -> Bool in
        let accountId = account.peerId.toInt64()
        guard var records = nexgramReadLocalGiftStore(transaction: transaction, accountId: accountId),
              let index = records.firstIndex(where: { $0.gift.slug.lowercased() == valid.lowercased() }) else { return false }
        let previous = records[index]
        if pinned && !previous.pinned {
            let pinnedCount = records.filter { $0.pinned }.count
            guard pinnedCount < nexgramLocalPinnedGiftsLimit else { return false }
        }
        records[index] = NexgramLocalGift(gift: previous.gift, addedAt: previous.addedAt, pinned: pinned, visibleInProfile: previous.visibleInProfile)
        return nexgramWriteLocalGiftStore(accountId: accountId, records: records)
    }
}

public func nexgramSetLocalGiftVisible(account: Account, slug: String, visible: Bool) -> Signal<Bool, NoError> {
    guard let valid = nexgramLocalGiftSlug(from: slug) else { return .single(false) }
    return account.postbox.transaction { transaction -> Bool in
        let accountId = account.peerId.toInt64()
        guard var records = nexgramReadLocalGiftStore(transaction: transaction, accountId: accountId),
              let index = records.firstIndex(where: { $0.gift.slug.lowercased() == valid.lowercased() }) else { return false }
        let previous = records[index]
        records[index] = NexgramLocalGift(gift: previous.gift, addedAt: previous.addedAt, pinned: previous.pinned, visibleInProfile: visible)
        return nexgramWriteLocalGiftStore(accountId: accountId, records: records)
    }
}

public func nexgramRemoveLocalGift(account: Account, slug: String) -> Signal<Never, NoError> {
    guard let valid = nexgramLocalGiftSlug(from: slug) else { return .complete() }
    return account.postbox.transaction { transaction -> Bool in
        let accountId = account.peerId.toInt64()
        guard var records = nexgramReadLocalGiftStore(transaction: transaction, accountId: accountId) else { return false }
        records.removeAll(where: { $0.gift.slug.lowercased() == valid.lowercased() })
        return nexgramWriteLocalGiftStore(accountId: accountId, records: records)
    }
    |> map { saved -> Void in
        if saved { nexgramRemoveOfflineGiftMedia(account: account, slug: valid) }
    }
    |> ignoreValues
}

public func nexgramClearLocalGifts(account: Account) -> Signal<Never, NoError> {
    return account.postbox.transaction { transaction -> Void in
        let accountId = account.peerId.toInt64()
        guard nexgramReadLocalGiftStore(transaction: transaction, accountId: accountId) != nil else { return }
        let _ = nexgramWriteLocalGiftStore(accountId: accountId, records: [])
    } |> ignoreValues
}

// Local-only rules. The source message and Telegram ownership are never changed.
// The original TelegramMediaAction must remain untouched; callers may use a
// matching rule solely while drawing an incoming message.
public struct NexgramGiftAppearanceRule: Codable, Equatable {
    public let sourceGiftId: Int64
    public let appearance: StarGift.UniqueGift
    public let enabled: Bool

    public init(sourceGiftId: Int64, appearance: StarGift.UniqueGift, enabled: Bool) {
        self.sourceGiftId = sourceGiftId
        self.appearance = appearance
        self.enabled = enabled
    }
}

private struct NexgramGiftAppearanceStore: Codable {
    let version: Int
    var rules: [NexgramGiftAppearanceRule]
}

private let nexgramGiftAppearanceRulesLimit = 256

// nil means unreadable/corrupt, not an empty list: do not silently overwrite it.
private func nexgramReadGiftAppearanceRules(accountId: Int64) -> [NexgramGiftAppearanceRule]? {
    guard let data = SGSimpleSettings.shared.nexgramGiftAppearanceRulesData(accountId: accountId) else {
        return []
    }
    guard let store = try? JSONDecoder().decode(NexgramGiftAppearanceStore.self, from: data),
          store.version == 1, store.rules.count <= nexgramGiftAppearanceRulesLimit else { return nil }
    var ids = Set<Int64>()
    for rule in store.rules {
        guard rule.sourceGiftId != 0, ids.insert(rule.sourceGiftId).inserted,
              nexgramLocalGiftSlug(from: rule.appearance.slug) != nil else { return nil }
    }
    return store.rules
}

private func nexgramWriteGiftAppearanceRules(accountId: Int64, rules: [NexgramGiftAppearanceRule]) -> Bool {
    let store = NexgramGiftAppearanceStore(version: 1, rules: rules)
    guard let data = try? JSONEncoder().encode(store),
          let verified = try? JSONDecoder().decode(NexgramGiftAppearanceStore.self, from: data),
          verified.version == 1, verified.rules == rules else { return false }
    return SGSimpleSettings.shared.setNexgramGiftAppearanceRulesData(data, accountId: accountId)
}

/// Read an account's rules. nil reports corrupt/unreadable storage.
public func nexgramGiftAppearanceRules(account: Account) -> Signal<[NexgramGiftAppearanceRule]?, NoError> {
    return account.postbox.transaction { _ in
        nexgramReadGiftAppearanceRules(accountId: account.peerId.toInt64())
    }
}

/// Add or replace one rule per original gift ID. Serialized via this account's Postbox.
public func nexgramSetGiftAppearanceRule(account: Account, rule: NexgramGiftAppearanceRule) -> Signal<Bool, NoError> {
    guard rule.sourceGiftId != 0, nexgramLocalGiftSlug(from: rule.appearance.slug) != nil else { return .single(false) }
    return account.postbox.transaction { _ -> Bool in
        let accountId = account.peerId.toInt64()
        guard var rules = nexgramReadGiftAppearanceRules(accountId: accountId) else { return false }
        if let index = rules.firstIndex(where: { $0.sourceGiftId == rule.sourceGiftId }) {
            rules[index] = rule
        } else {
            guard rules.count < nexgramGiftAppearanceRulesLimit else { return false }
            rules.append(rule)
        }
        return nexgramWriteGiftAppearanceRules(accountId: accountId, rules: rules)
    }
}

/// Replace a rule and its source ID atomically; never replace a second rule.
public func nexgramReplaceGiftAppearanceRule(account: Account, previousSourceGiftId: Int64, rule: NexgramGiftAppearanceRule) -> Signal<Bool, NoError> {
    guard rule.sourceGiftId != 0, nexgramLocalGiftSlug(from: rule.appearance.slug) != nil else { return .single(false) }
    return account.postbox.transaction { _ -> Bool in
        let accountId = account.peerId.toInt64()
        guard var rules = nexgramReadGiftAppearanceRules(accountId: accountId),
              let index = rules.firstIndex(where: { $0.sourceGiftId == previousSourceGiftId }) else { return false }
        guard !rules.enumerated().contains(where: { $0.offset != index && $0.element.sourceGiftId == rule.sourceGiftId }) else { return false }
        rules[index] = rule
        return nexgramWriteGiftAppearanceRules(accountId: accountId, rules: rules)
    }
}

public func nexgramRemoveGiftAppearanceRule(account: Account, sourceGiftId: Int64) -> Signal<Bool, NoError> {
    return account.postbox.transaction { _ -> Bool in
        let accountId = account.peerId.toInt64()
        guard var rules = nexgramReadGiftAppearanceRules(accountId: accountId) else { return false }
        rules.removeAll(where: { $0.sourceGiftId == sourceGiftId })
        return nexgramWriteGiftAppearanceRules(accountId: accountId, rules: rules)
    }
}

/// Pure selection helper: never match by price, emoji or title, or for outgoing gifts.
public func nexgramGiftAppearance(rules: [NexgramGiftAppearanceRule], sourceGiftId: Int64, isIncoming: Bool) -> StarGift.UniqueGift? {
    guard isIncoming else { return nil }
    return rules.first(where: { $0.enabled && $0.sourceGiftId == sourceGiftId })?.appearance
}

/// Synchronous snapshot for layout only. Updates still go through account transactions.
public func nexgramGiftAppearanceSnapshot(accountId: Int64, sourceGiftId: Int64, isIncoming: Bool) -> StarGift.UniqueGift? {
    guard isIncoming, let rules = nexgramReadGiftAppearanceRules(accountId: accountId) else { return nil }
    return nexgramGiftAppearance(rules: rules, sourceGiftId: sourceGiftId, isIncoming: true)
}

public let nexgramGiftAppearanceChangedNotification = SGSimpleSettings.nexgramGiftAppearanceRulesChanged
