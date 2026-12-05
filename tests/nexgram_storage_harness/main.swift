// Media/network persistence is exercised separately on iOS, not in this mock.
var canSaveOfflineMedia = true
func nexgramPrepareOfflineGiftMedia(account: Account, gift: StarGift.UniqueGift) -> Signal<Bool, NoError> { .single(canSaveOfflineMedia) }
func nexgramRestoreOfflineGiftMedia(account: Account, gift: StarGift.UniqueGift) {}
func nexgramRemoveOfflineGiftMedia(account: Account, slug: String) {}
func nexgramScheduleOfflineGiftBackfill(account: Account, gift: StarGift.UniqueGift) {}

import Foundation
import Postbox
import SwiftSignalKit
import SGSimpleSettings
public enum StarGift {
    case unique(UniqueGift)
    public struct UniqueGift: Codable, Equatable { public let slug: String; public let title: String; public let number: Int; public init(_ slug: String, _ number: Int) { self.slug = slug; self.title = "Gift"; self.number = number } }
}
public final class TelegramMediaAction: Media {
    public enum Action {
        case starGiftUnique(StarGift, Bool, Bool, Bool, Int?, Int?, Bool, Bool, Int?, Int?, Int?, Int?, Int?, Int?, Int?, Bool, Bool, Int?, Bool, String?, Int?, Bool)
        case other
    }
    public let action: Action
    init(_ action: Action) { self.action = action }
}
public final class Account { public let peerId: PeerId; public let postbox = Postbox(); init(_ id: Int64) { peerId = PeerId(value: id) } }
enum FetchError: Error { case failure }
var remoteGifts: [String: StarGift.UniqueGift] = [:]
func _internal_getUniqueStarGift(account: Account, slug: String) -> Signal<StarGift.UniqueGift, FetchError> {
    if let gift = remoteGifts[slug] { return .single(gift) }
    return .fail(.failure)
}

precondition(nexgramLocalGiftSlug(from: "https://t.me/nft/PlushPepe-1") == "PlushPepe-1")
precondition(nexgramLocalGiftSlug(from: "tg://nft?slug=PlushPepe-1") == "PlushPepe-1")
precondition(nexgramLocalGiftSlug(from: "tg://nft?slug=PlushPepe-1&slug=Other-2") == nil)
precondition(nexgramLocalGiftSlug(from: "https://evil.example/nft/PlushPepe-1") == nil)
let account = Account(777)
let first = NexgramLocalGift(gift: .init("Duck-1", 1), addedAt: 101, pinned: false, visibleInProfile: true)
let second = NexgramLocalGift(gift: .init("Duck-2", 2), addedAt: 102, pinned: true, visibleInProfile: false)
account.postbox.tx.entries = [OrderedItemListEntry(contents: CodableEntry(first)), OrderedItemListEntry(contents: CodableEntry(second))]
func read() -> [NexgramLocalGift] { var result: [NexgramLocalGift] = []; let _ = nexgramLocalGifts(account: account).start(next: { result = $0 }); return result }
func boolean(_ signal: Signal<Bool, NoError>) -> Bool { var value = false; let _ = signal.start(next: { value = $0 }); return value }
let migrated = read()
precondition(migrated == [second, first])
let encoded = SGSimpleSettings.shared.nexgramLocalGiftsData(accountId: 777)!
let object = try! JSONSerialization.jsonObject(with: encoded) as! [String: Any]
let raw = object["records"] as! [[String: Any]]
precondition(raw.map { ($0["gift"] as! [String: Any])["slug"] as! String } == ["Duck-1", "Duck-2"])
precondition(read() == migrated && read() == migrated) // repeated starts do not re-import
precondition(boolean(nexgramSetLocalGiftPinned(account: account, slug: "duck-1", pinned: true)))
precondition(read().filter { $0.pinned }.count == 2)
precondition(boolean(nexgramSetLocalGiftPinned(account: account, slug: "duck-1", pinned: false)))
let afterUnpin = read()
precondition(afterUnpin.count == 2 && afterUnpin.first(where: { $0.gift.slug == "Duck-1" })?.pinned == false)
precondition(afterUnpin.filter { $0.pinned }.map { $0.gift.slug } == ["Duck-2"])
print("Pin/unpin preserves both collection records and removes only the chosen pin.")
let _ = nexgramRemoveLocalGift(account: account, slug: "duck-1").start()
precondition(read() == [second] && read() == [second]) // legacy backup never resurrects removed item
precondition(account.postbox.tx.entries.count == 2)
SGSimpleSettings.shared.failWrites = true
precondition(!boolean(nexgramSetLocalGiftPinned(account: account, slug: "Duck-2", pinned: false)))
precondition(read() == [second])
SGSimpleSettings.shared.failWrites = false
let other = Account(778)
other.postbox.tx.entries = [OrderedItemListEntry(contents: CodableEntry(first))]
let _ = nexgramLocalGifts(account: other).start()
precondition(SGSimpleSettings.shared.nexgramLocalGiftsData(accountId: 778) != nil)
print("Storage logic harness passed: migration order, metadata, idempotence, pin, remove, failed write and account isolation. Postbox/SG settings are mocks.")
let failedAccount = Account(779)
failedAccount.postbox.tx.entries = [OrderedItemListEntry(contents: CodableEntry(first))]
SGSimpleSettings.shared.failWrites = true
var fallback: [NexgramLocalGift] = []
let _ = nexgramLocalGifts(account: failedAccount).start(next: { fallback = $0 })
precondition(fallback == [first] && SGSimpleSettings.shared.nexgramLocalGiftsData(accountId: 779) == nil)
SGSimpleSettings.shared.failWrites = false
let _ = nexgramLocalGifts(account: failedAccount).start()
precondition(SGSimpleSettings.shared.nexgramLocalGiftsData(accountId: 779) != nil)
let broken = Account(780)
broken.postbox.tx.entries = [OrderedItemListEntry(contents: CodableEntry(first))]
SGSimpleSettings.shared.storage[780] = Data("not a valid envelope".utf8)
var brokenResult: [NexgramLocalGift] = []
let _ = nexgramLocalGifts(account: broken).start(next: { brokenResult = $0 })
precondition(brokenResult == [first])
precondition(SGSimpleSettings.shared.storage[780] == Data("not a valid envelope".utf8))
precondition(!boolean(nexgramSetLocalGiftPinned(account: broken, slug: "Duck-1", pinned: true)))
let limited = Account(781)
limited.postbox.tx.entries = (1...7).map { index in
    OrderedItemListEntry(contents: CodableEntry(NexgramLocalGift(gift: .init("Duck-\(index)", index), addedAt: Int32(index), pinned: index <= 6)))
}
precondition(!boolean(nexgramSetLocalGiftPinned(account: limited, slug: "Duck-7", pinned: true)))
precondition(boolean(nexgramSetLocalGiftPinned(account: limited, slug: "Duck-1", pinned: false)))
precondition(boolean(nexgramSetLocalGiftPinned(account: limited, slug: "Duck-7", pinned: true)))
var updated: NexgramLocalGiftSaveResult?
let _ = nexgramSaveLocalGift(account: limited, requestedSlug: "DUCK-7", gift: .init("Duck-7", 7)).start(next: { updated = $0 })
if case .saved? = updated {} else { preconditionFailure("upsert failed") }
var limitedRecords: [NexgramLocalGift] = []
let _ = nexgramLocalGifts(account: limited).start(next: { limitedRecords = $0 })
precondition(limitedRecords.count == 7 && limitedRecords.first?.gift.slug == "Duck-7" && limitedRecords.first?.addedAt == 7 && limitedRecords.first?.pinned == true)
print("Additional harness checks passed: failed migration, corrupt envelope, pin limit and upsert metadata.")

let cachedAccount = Account(782)
let knownGift = StarGift.UniqueGift("CachedDuck-12", 12)
let knownAction = TelegramMediaAction(.starGiftUnique(.unique(knownGift), false, false, false, nil, nil, false, false, nil, nil, nil, nil, nil, nil, nil, false, false, nil, false, nil, nil, false))
cachedAccount.postbox.tx.messages[PeerId(value: 44)] = [Message(media: [knownAction])]
var knownResult: NexgramLocalGiftSaveResult?
let _ = nexgramFetchAndSaveLocalGift(account: cachedAccount, input: "https://t.me/nft/CachedDuck-12").start(next: { knownResult = $0 })
if case .saved? = knownResult {} else { preconditionFailure("cached exact gift not saved") }
var missingResult: NexgramLocalGiftSaveResult?
let _ = nexgramFetchAndSaveLocalGift(account: cachedAccount, input: "https://t.me/nft/CachedDuck-13").start(next: { missingResult = $0 })
if case .fetchFailed? = missingResult {} else { preconditionFailure("uncached instance must not be invented") }
remoteGifts["NewDuck-99"] = .init("NewDuck-99", 99)
var remoteResult: NexgramLocalGiftSaveResult?
let _ = nexgramFetchAndSaveLocalGift(account: cachedAccount, input: "https://t.me/nft/NewDuck-99").start(next: { remoteResult = $0 })
if case .saved? = remoteResult {} else { preconditionFailure("uncached exact gift lookup failed") }
remoteGifts["WrongDuck-2"] = .init("OtherDuck-2", 2)
var wrongResult: NexgramLocalGiftSaveResult?
let _ = nexgramFetchAndSaveLocalGift(account: cachedAccount, input: "WrongDuck-2").start(next: { wrongResult = $0 })
if case .invalidOrMismatchedSlug? = wrongResult {} else { preconditionFailure("wrong fetched slug must be rejected") }
print("Gift lookup harness passed: local, remote, missing and mismatched slugs; Postbox and network are mocks.")

canSaveOfflineMedia = false
var noMediaResult: NexgramLocalGiftSaveResult?
let _ = nexgramSaveLocalGift(account: cachedAccount, requestedSlug: "OfflineDuck-4", gift: .init("OfflineDuck-4", 4)).start(next: { noMediaResult = $0 })
if case .savedWithoutOfflineMedia? = noMediaResult {} else { preconditionFailure("media failure must be reported distinctly") }
var savedWithoutMedia: [NexgramLocalGift] = []
let _ = nexgramLocalGifts(account: cachedAccount).start(next: { savedWithoutMedia = $0 })
precondition(savedWithoutMedia.contains(where: { $0.gift.slug == "OfflineDuck-4" }), "metadata remains available even if media fetch fails")
print("Partial save is reported and retains the record; media fetch is mocked.")
