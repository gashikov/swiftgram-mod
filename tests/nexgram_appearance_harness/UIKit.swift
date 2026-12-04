import Foundation
public final class UIColor: Equatable {
    public let rgb: UInt32
    public init(rgb: UInt32) { self.rgb = rgb }
    public init(hue: CGFloat, saturation: CGFloat, brightness: CGFloat, alpha: CGFloat) { self.rgb = 0 }
    public func getHue(_ hue: inout CGFloat, saturation: inout CGFloat, brightness: inout CGFloat, alpha: inout CGFloat) -> Bool { return false }
    public static func ==(lhs: UIColor, rhs: UIColor) -> Bool { return lhs.rgb == rhs.rgb }
}
