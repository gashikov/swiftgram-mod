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
    public init() {}
    public func getOrderedListItems(collectionId: Int32) -> [OrderedItemListEntry] { entries }
    public func getOrderedListItemIds(collectionId: Int32) -> [Int] { Array(entries.indices) }
}
public final class Postbox {
    public let tx = Transaction()
    public init() {}
    public func transaction<T>(_ f: @escaping (Transaction) -> T) -> Signal<T, NoError> { Signal.single(f(tx)) }
}
