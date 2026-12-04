import Foundation
import Postbox
import SwiftSignalKit

private let nexgramGiftMediaDiskQueue = DispatchQueue(label: "nexgram.gift-media.disk")

// Each file belongs to one explicitly saved gift. This is private account data,
// separate from the evictable MediaBox cache. It never implies NFT ownership.
private func nexgramGiftMediaFiles(_ gift: StarGift.UniqueGift) -> [TelegramMediaFile] {
    var result: [TelegramMediaFile] = []
    for attribute in gift.attributes {
        switch attribute {
        case let .model(_, file, _, _), let .pattern(_, file, _):
            if !result.contains(where: { $0.resource.id == file.resource.id }) { result.append(file) }
        default:
            break
        }
    }
    return result
}

private func nexgramGiftMediaPath(account: Account, gift: StarGift.UniqueGift, file: TelegramMediaFile) -> String? {
    guard let slug = nexgramLocalGiftSlug(from: gift.slug), let data = file.resource.id.stringRepresentation.data(using: .utf8) else { return nil }
    let name = data.base64EncodedString().replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "=", with: "")
    return account.basePath + "/nexgram-gift-media/" + slug.lowercased() + "/" + name
}

private func nexgramGiftMediaBackupExists(_ path: String) -> Bool {
    guard let attributes = try? FileManager.default.attributesOfItem(atPath: path),
          let size = attributes[.size] as? NSNumber else { return false }
    return size.int64Value > 0
}

/// Restore a saved gift's model and pattern into MediaBox before rendering it.
/// Backups stay in the account directory even when Telegram's cache is cleared.
func nexgramRestoreOfflineGiftMedia(account: Account, gift: StarGift.UniqueGift) {
    let mediaBox = account.postbox.mediaBox
    for file in nexgramGiftMediaFiles(gift) {
        guard mediaBox.completedResourcePath(file.resource) == nil,
              let path = nexgramGiftMediaPath(account: account, gift: gift, file: file),
              let data = try? Data(contentsOf: URL(fileURLWithPath: path)), !data.isEmpty else { continue }
        mediaBox.storeResourceData(file.resource.id, data: data, synchronous: true)
    }
}

/// Remove only this account's backup for the selected local gift.
func nexgramRemoveOfflineGiftMedia(account: Account, slug: String) {
    guard let valid = nexgramLocalGiftSlug(from: slug) else { return }
    let path = account.basePath + "/nexgram-gift-media/" + valid.lowercased()
    nexgramGiftMediaDiskQueue.sync { try? FileManager.default.removeItem(atPath: path) }
}

/// Fetch and persist only the model/pattern for this saved instance. Completion
/// reports whether offline bytes really exist, not merely whether metadata saved.
func nexgramPrepareOfflineGiftMedia(account: Account, gift: StarGift.UniqueGift) -> Signal<Bool, NoError> {
    let files = nexgramGiftMediaFiles(gift)
    let hasModel = gift.attributes.contains { if case .model = $0 { return true }; return false }
    let hasPattern = gift.attributes.contains { if case .pattern = $0 { return true }; return false }
    guard hasModel && hasPattern && !files.isEmpty else { return .single(false) }
    nexgramRestoreOfflineGiftMedia(account: account, gift: gift)
    let mediaBox = account.postbox.mediaBox
    let signals: [Signal<Bool, NoError>] = files.map { file in
        guard let destination = nexgramGiftMediaPath(account: account, gift: gift, file: file) else { return .single(false) }
        if nexgramGiftMediaBackupExists(destination) { return .single(true) }
        let request = fetchedMediaResource(mediaBox: mediaBox, userLocation: .other, userContentType: .sticker, reference: .media(media: .standalone(media: file), resource: file.resource))
        |> ignoreValues
        |> map { _ -> Bool in }
        |> then(.single(true))
        |> `catch` { _ -> Signal<Bool, NoError> in .single(false) }
        |> timeout(30.0, queue: Queue.mainQueue(), alternate: .single(false))
        return request |> map { success -> Bool in
            guard success, let source = mediaBox.completedResourcePath(file.resource),
                  let data = try? Data(contentsOf: URL(fileURLWithPath: source)), !data.isEmpty else { return false }
            return nexgramGiftMediaDiskQueue.sync {
                guard nexgramLocalGiftIsStillSaved(account: account, slug: gift.slug) else { return false }
                do {
                    let url = URL(fileURLWithPath: destination)
                    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
                    try data.write(to: url, options: .atomic)
                    return true
                } catch { return false }
            }
        }
    }
    return combineLatest(signals) |> map { $0.allSatisfy { $0 } }
}

// Earlier versions saved metadata without media. Backfill only the user's saved
// records, in a bounded queue; never enumerate or download the NFT catalogue.
private enum NexgramGiftMediaBackfill {
    struct Job {
        let account: Account
        let gift: StarGift.UniqueGift
    }
    static let queue = DispatchQueue(label: "nexgram.gift-media.backfill")
    static var attempted = Set<String>()
    static var waiting: [Job] = []
    static var active = 0

    static func enqueue(account: Account, gift: StarGift.UniqueGift) {
        let files = nexgramGiftMediaFiles(gift)
        guard !files.isEmpty, files.contains(where: { file in
            guard let path = nexgramGiftMediaPath(account: account, gift: gift, file: file) else { return false }
            return !nexgramGiftMediaBackupExists(path)
        }) else { return }
        let key = account.basePath + "/" + gift.slug.lowercased()
        queue.async {
            guard attempted.insert(key).inserted else { return }
            waiting.append(Job(account: account, gift: gift))
            pump()
        }
    }

    private static func pump() {
        while active < 3 && !waiting.isEmpty {
            let job = waiting.removeFirst()
            active += 1
            let _ = nexgramPrepareOfflineGiftMedia(account: job.account, gift: job.gift).startStandalone(next: { _ in
                queue.async {
                    active -= 1
                    pump()
                }
            })
        }
    }
}

func nexgramScheduleOfflineGiftBackfill(account: Account, gift: StarGift.UniqueGift) {
    NexgramGiftMediaBackfill.enqueue(account: account, gift: gift)
}
