import Foundation
import Postbox
import SwiftSignalKit
public struct EnginePeer { public let id: PeerId; public init?(_ peer: Peer) { self.id = peer.id } }
public final class Account {
    public let peerId: PeerId
    public let postbox = Postbox()
    init(_ id: Int64) { peerId = PeerId(id) }
}
public enum Namespaces { public enum Message { public static let allNonRegular: Set<Int32> = [3, 4, 5, 6, 8, 9, 10] } }
public final class TelegramMediaAction: Media {}
public final class TelegramMediaImage: Media {}
public final class TelegramMediaFile: Media {
    let isVoice: Bool
    let isVideo: Bool
    let isInstantVideo: Bool
    let isSticker: Bool
    let isAnimated: Bool
    init(voice: Bool = false, video: Bool = false, round: Bool = false, sticker: Bool = false, animated: Bool = false) {
        isVoice = voice; isVideo = video; isInstantVideo = round; isSticker = sticker; isAnimated = animated
    }
}
let account = Account(1)
let now = Date(timeIntervalSince1970: 1_765_195_200)
let yesterday = Int32(now.timeIntervalSince1970 - 86_400)
let old = Int32(now.timeIntervalSince1970 - 45 * 86_400)
let today = Int32(now.timeIntervalSince1970)
let a = PeerId(2), b = PeerId(3)
account.postbox.tx.messages[a] = [
    Message(media: [TelegramMediaImage()], timestamp: today),
    Message(media: [TelegramMediaFile(voice: true)], timestamp: yesterday),
    Message(flags: .Incoming, timestamp: today),
    Message(flags: .Unsent, timestamp: today),
    Message(namespace: 3, timestamp: today),
    Message(media: [TelegramMediaAction()], timestamp: today)
]
account.postbox.tx.messages[b] = [
    Message(media: [TelegramMediaFile(video: true), TelegramMediaFile()], timestamp: today),
    Message(flags: .Incoming, timestamp: old)
]
var result: NexgramLocalStatistics?
let _ = nexgramLocalStatistics(account: account, now: now).start(next: { result = $0 })
let stats = result!
precondition(stats.sent == 3 && stats.received == 2)
precondition(stats.photos == 1 && stats.videos == 1 && stats.files == 1 && stats.voices == 1)
precondition(stats.days.count == 30)
precondition(stats.days.suffix(7).reduce(0) { $0 + $1.sent } == 3)
precondition(Set(stats.days.suffix(7).flatMap { $0.activePeerIds }) == Set([2, 3]))
precondition(stats.days.last?.sent == 2 && stats.days.last?.received == 1)
precondition(stats.days.flatMap { $0.topChats }.filter { $0.peer.id == a }.reduce(0) { $0 + $1.sent } == 2)
let empty = Account(5)
var emptyResult: NexgramLocalStatistics?
let _ = nexgramLocalStatistics(account: empty, now: now).start(next: { emptyResult = $0 })
precondition(emptyResult?.sent == 0 && emptyResult?.received == 0)
print("Local statistics harness passed: counts, media, periods, active chat union, top peer and account isolation. Postbox is mocked.")
