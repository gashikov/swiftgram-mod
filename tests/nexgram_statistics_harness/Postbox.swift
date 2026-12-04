import Foundation
import SwiftSignalKit
public struct PeerId: Hashable {
    public let value: Int64
    public init(_ value: Int64) { self.value = value }
    public func toInt64() -> Int64 { value }
}
public struct MessageId { public let namespace: Int32; public init(_ namespace: Int32) { self.namespace = namespace } }
public struct MessageFlags: OptionSet {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let Unsent = MessageFlags(rawValue: 1)
    public static let Failed = MessageFlags(rawValue: 2)
    public static let Incoming = MessageFlags(rawValue: 4)
    public static let Sending = MessageFlags(rawValue: 8)
}
public protocol Media {}
public struct Message {
    public let id: MessageId
    public let flags: MessageFlags
    public let media: [Media]
    public let timestamp: Int32
    public init(namespace: Int32 = 0, flags: MessageFlags = [], media: [Media] = [], timestamp: Int32) {
        self.id = MessageId(namespace); self.flags = flags; self.media = media; self.timestamp = timestamp
    }
}
public struct Peer { public let id: PeerId; public init(_ id: PeerId) { self.id = id } }
public final class Transaction {
    public var messages: [PeerId: [Message]] = [:]
    public func chatListGetAllPeerIds() -> [PeerId] { Array(messages.keys) }
    public func getPeer(_ id: PeerId) -> Peer? { Peer(id) }
    public func withAllMessages(peerId: PeerId, namespace: Int32?, reversed: Bool, _ f: (Message) -> Bool) {
        for message in messages[peerId] ?? [] { if !f(message) { break } }
    }
}
public final class Postbox {
    public let tx = Transaction()
    public init() {}
    public func transaction<T>(_ f: @escaping (Transaction) -> T) -> Signal<T, NoError> { .single(f(tx)) }
}
