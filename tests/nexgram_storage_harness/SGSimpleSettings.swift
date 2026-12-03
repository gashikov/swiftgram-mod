import Foundation
public final class SGSimpleSettings {
    public static let shared = SGSimpleSettings()
    public static let nexgramLocalGiftsChanged = Notification.Name("SGNexgramLocalGiftsChanged")
    public var storage: [Int64: Data] = [:]
    public var failWrites = false
    public func nexgramLocalGiftsData(accountId: Int64) -> Data? { storage[accountId] }
    public func setNexgramLocalGiftsData(_ data: Data, accountId: Int64) -> Bool {
        guard !failWrites else { return false }
        storage[accountId] = data
        return true
    }
}
