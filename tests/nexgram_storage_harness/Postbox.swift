import Foundation
import SwiftSignalKit
public final class CodableEntry {
    let data: Data
    public init<T: Codable>(_ value: T) { data = try! JSONEncoder().encode(value) }
    public func get<T: Codable>(_ type: T.Type) -> T? { try? JSONDecoder().decode(type, from: data) }
}
public struct OrderedItemListEntry {
    public let contents: CodableEntry
    public init(contents: CodableEntry) { self.contents = contents }
}
public final class Transaction {
    public var entries: [OrderedItemListEntry] = []
    public var messages: [PeerId: [Message]] = [:]
    public func chatListGetAllPeerIds() -> [PeerId] { Array(messages.keys) }
    public func withAllMessages(peerId: PeerId, namespace: Int32?, reversed: Bool, _ f: (Message) -> Bool) {
        for message in messages[peerId] ?? [] { if !f(message) { break } }
    }
    public init() {}
    public func getOrderedListItems(collectionId: Int32) -> [OrderedItemListEntry] { entries }
    public func getOrderedListItemIds(collectionId: Int32) -> [Int] { Array(entries.indices) }
}
public final class Postbox {
    public let tx = Transaction()
    public init() {}
    public func transaction<T>(_ f: @escaping (Transaction) -> T) -> Signal<T, NoError> { Signal.single(f(tx)) }
}

public struct PeerId: Hashable {
    public let value: Int64
    public init(value: Int64) { self.value = value }
    public func toInt64() -> Int64 { value }
}
public protocol Media {}
public struct Message {
    public let media: [Media]
    public init(media: [Media]) { self.media = media }
}
