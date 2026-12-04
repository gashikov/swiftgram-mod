import Foundation
import Postbox
import SwiftSignalKit

/// Snapshot of messages available in this account's local chat list and history.
/// This is not a server-wide total: histories with holes, deleted chats and messages
/// not downloaded to the device cannot be counted.
public struct NexgramLocalStatistics {
    public struct Day {
        public let date: Date
        public let sent: Int
        public let received: Int
        public let activePeerIds: [Int64]
        public let topChats: [(peer: EnginePeer, sent: Int)]
    }
    public let scannedAt: Date
    public let sent: Int
    public let received: Int
    public let photos: Int
    public let videos: Int
    public let files: Int
    public let voices: Int
    public let days: [Day]
}

/// One transaction per explicit refresh; no history loading, bot, or network call.
/// Thirty calendar days are captured together so changing period does not rescan.
public func nexgramLocalStatistics(account: Account, now: Date = Date()) -> Signal<NexgramLocalStatistics, NoError> {
    let calendar = Calendar.current
    let today = calendar.startOfDay(for: now)
    let starts: [Date] = (0..<30).reversed().compactMap { calendar.date(byAdding: .day, value: -$0, to: today) }
    let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) ?? now
    return account.postbox.transaction { transaction -> NexgramLocalStatistics in
        var sent = 0, received = 0, photos = 0, videos = 0, files = 0, voices = 0
        var dailySent = [Int](repeating: 0, count: starts.count)
        var dailyReceived = [Int](repeating: 0, count: starts.count)
        var dailyChats = [Set<PeerId>](repeating: Set(), count: starts.count)
        var dailyTop = [[PeerId: Int]](repeating: [:], count: starts.count)
        var peers = Set(transaction.chatListGetAllPeerIds())
        peers.insert(account.peerId)
        for peerId in peers {
            transaction.withAllMessages(peerId: peerId, namespace: nil, reversed: true, { message in
                // Scheduled/quick reply/service and failed/unsent records are not sent messages.
                guard !Namespaces.Message.allNonRegular.contains(message.id.namespace),
                      !message.flags.contains(.Unsent), !message.flags.contains(.Failed),
                      !message.flags.contains(.Sending),
                      !message.media.contains(where: { $0 is TelegramMediaAction }) else { return true }
                let incoming = message.flags.contains(.Incoming)
                if incoming {
                    received += 1
                } else {
                    sent += 1
                    for media in message.media {
                        if media is TelegramMediaImage {
                            photos += 1
                        } else if let file = media as? TelegramMediaFile {
                            if file.isVoice { voices += 1 }
                            else if file.isVideo || file.isInstantVideo { videos += 1 }
                            else if !file.isSticker && !file.isAnimated { files += 1 }
                        }
                    }
                }
                let date = Date(timeIntervalSince1970: TimeInterval(message.timestamp))
                if date >= (starts.first ?? today) && date < tomorrow,
                   let index = starts.lastIndex(where: { $0 <= date }) {
                    if incoming { dailyReceived[index] += 1 } else { dailySent[index] += 1; dailyTop[index][peerId, default: 0] += 1 }
                    dailyChats[index].insert(peerId)
                }
                return true
            })
        }
        let days = starts.enumerated().map { index, date -> NexgramLocalStatistics.Day in
            let top = dailyTop[index].compactMap { peerId, count -> (peer: EnginePeer, sent: Int)? in
                guard let peer = transaction.getPeer(peerId).flatMap({ EnginePeer($0) }) else { return nil }
                return (peer: peer, sent: count)
            }
            return NexgramLocalStatistics.Day(date: date, sent: dailySent[index], received: dailyReceived[index], activePeerIds: dailyChats[index].map { $0.toInt64() }, topChats: top)
        }
        return NexgramLocalStatistics(scannedAt: now, sent: sent, received: received, photos: photos, videos: videos, files: files, voices: voices, days: days)
    }
}
