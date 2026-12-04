import Foundation
import Postbox
import SwiftSignalKit

final class TelegramMediaFile { let resource: MediaResource; init(_ id: String) { resource = MediaResource(id) } }
struct StarGift {
    struct UniqueGift {
        enum Attribute { case model(String, TelegramMediaFile, Int, Bool); case pattern(String, TelegramMediaFile, Int); case backdrop }
        let slug: String
        let attributes: [Attribute]
    }
}
final class Account { let basePath: String; let postbox: Postbox; init(_ path: String) { basePath = path; postbox = Postbox(path: path + "/cache") } }
var metadataIsStillSaved = true
func nexgramLocalGiftIsStillSaved(account: Account, slug: String) -> Bool { metadataIsStillSaved }
func nexgramLocalGiftSlug(from input: String) -> String? { input.contains("/") || !input.contains("-") ? nil : input }
enum FetchError: Error { case failed }
enum MediaResourceUserLocation { case other }
enum MediaResourceUserContentType { case sticker }
struct FileReference { let file: TelegramMediaFile; static func standalone(media: TelegramMediaFile) -> FileReference { .init(file: media) } }
struct ResourceReference { let resource: MediaResource; static func media(media: FileReference, resource: MediaResource) -> ResourceReference { .init(resource: resource) } }
var online = true
var requestCount = 0
func fetchedMediaResource(mediaBox: MediaBox, userLocation: MediaResourceUserLocation, userContentType: MediaResourceUserContentType, reference: ResourceReference) -> Signal<Int, FetchError> {
    requestCount += 1
    if !online && mediaBox.completedResourcePath(reference.resource) == nil { return .fail(.failed) }
    if mediaBox.completedResourcePath(reference.resource) == nil { mediaBox.storeResourceData(reference.resource.id, data: Data(reference.resource.id.stringRepresentation.utf8)) }
    return .complete()
}
let base = NSTemporaryDirectory() + "nexgram-offline-harness-" + UUID().uuidString
let account = Account(base + "/account-a")
let other = Account(base + "/account-b")
let model = TelegramMediaFile("model-1"), pattern = TelegramMediaFile("pattern-2")
let gift = StarGift.UniqueGift(slug: "Duck-42", attributes: [.model("model", model, 1, false), .pattern("pattern", pattern, 1)])
func prepare(_ account: Account, _ gift: StarGift.UniqueGift) -> Bool { var result = false; let _ = nexgramPrepareOfflineGiftMedia(account: account, gift: gift).start(next: { result = $0 }); return result }
precondition(prepare(account, gift) && requestCount == 2)
try! FileManager.default.removeItem(atPath: account.postbox.mediaBox.path + "/model-1")
try! FileManager.default.removeItem(atPath: account.postbox.mediaBox.path + "/pattern-2")
online = false
nexgramRestoreOfflineGiftMedia(account: account, gift: gift)
precondition(account.postbox.mediaBox.completedResourcePath(model.resource) != nil && account.postbox.mediaBox.completedResourcePath(pattern.resource) != nil)
precondition(prepare(account, gift) && requestCount == 2)
precondition(!prepare(other, gift))
online = true
metadataIsStillSaved = false
precondition(!prepare(other, gift), "a removed gift must not gain a new backup")
metadataIsStillSaved = true
online = false
let missingPattern = StarGift.UniqueGift(slug: "Duck-43", attributes: [.model("model", model, 1, false)])
precondition(!prepare(account, missingPattern), "incomplete attributes are not reported as offline ready")
let invalid = StarGift.UniqueGift(slug: "../bad-1", attributes: gift.attributes)
precondition(!prepare(account, invalid))
nexgramRemoveOfflineGiftMedia(account: account, slug: "Duck-42")
try! FileManager.default.removeItem(atPath: account.postbox.mediaBox.path + "/model-1")
try! FileManager.default.removeItem(atPath: account.postbox.mediaBox.path + "/pattern-2")
nexgramRestoreOfflineGiftMedia(account: account, gift: gift)
precondition(account.postbox.mediaBox.completedResourcePath(model.resource) == nil && account.postbox.mediaBox.completedResourcePath(pattern.resource) == nil)
// Backfill older records asynchronously, bounded by the production coordinator.
online = true
let legacy = Account(base + "/legacy")
let oldModel = TelegramMediaFile("legacy-model"), oldPattern = TelegramMediaFile("legacy-pattern")
let oldGift = StarGift.UniqueGift(slug: "Duck-90", attributes: [.model("model", oldModel, 1, false), .pattern("pattern", oldPattern, 1)])
nexgramScheduleOfflineGiftBackfill(account: legacy, gift: oldGift)
let backup = legacy.basePath + "/nexgram-gift-media/duck-90/" + Data("legacy-pattern".utf8).base64EncodedString().replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "=", with: "")
let deadline = Date().addingTimeInterval(2)
while !FileManager.default.fileExists(atPath: backup) && Date() < deadline { Thread.sleep(forTimeInterval: 0.01) }
precondition(FileManager.default.fileExists(atPath: backup), "legacy gift media should be backfilled")
try! FileManager.default.removeItem(atPath: legacy.postbox.mediaBox.path + "/legacy-model")
try! FileManager.default.removeItem(atPath: legacy.postbox.mediaBox.path + "/legacy-pattern")
nexgramRestoreOfflineGiftMedia(account: legacy, gift: oldGift)
precondition(legacy.postbox.mediaBox.completedResourcePath(oldModel.resource) != nil && legacy.postbox.mediaBox.completedResourcePath(oldPattern.resource) != nil)
try? FileManager.default.removeItem(atPath: base)
print("Offline media harness passed: saved and legacy media persistence, cache restore, removal, account isolation and invalid slug. MediaBox and network are mocks.")
