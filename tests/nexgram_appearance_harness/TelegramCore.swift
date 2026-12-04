public struct PeerNameColor { public let rawValue: Int32; public init(rawValue: Int32) { self.rawValue = rawValue } }
public struct PeerCollectibleColor {
    public var darkAccentColor: UInt32? = nil
    public var accentColor: UInt32 = 0
    public var darkColors: [UInt32]? = nil
    public var colors: [UInt32] = []
}
public struct EngineAvailableColorOptions {
    public struct MultiColorPack { public var colors: [UInt32] = [] }
    public struct Variant { public var background = MultiColorPack(); public var palette = MultiColorPack(); public var stories: MultiColorPack? = nil }
    public struct Option {
        public var requiredChannelMinBoostLevel: Int32? = nil
        public var requiredGroupMinBoostLevel: Int32? = nil
        public var light = Variant()
        public var dark: Variant? = nil
    }
    public var options: [Int32: Option] = [:]
}
