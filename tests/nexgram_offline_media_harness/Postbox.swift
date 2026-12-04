import Foundation
public struct MediaResourceId: Equatable, Hashable { public let stringRepresentation: String; public init(_ s: String) { stringRepresentation = s } }
public final class MediaResource { public let id: MediaResourceId; public init(_ s: String) { id = MediaResourceId(s) } }
public final class MediaBox {
    public let path: String
    public init(_ path: String) { self.path = path; try! FileManager.default.createDirectory(atPath: path, withIntermediateDirectories: true) }
    public func completedResourcePath(_ resource: MediaResource) -> String? { let path = self.path + "/" + resource.id.stringRepresentation; return FileManager.default.fileExists(atPath: path) ? path : nil }
    public func storeResourceData(_ id: MediaResourceId, data: Data, synchronous: Bool = false) { try! data.write(to: URL(fileURLWithPath: path + "/" + id.stringRepresentation), options: .atomic) }
}
public final class Postbox { public let mediaBox: MediaBox; public init(path: String) { mediaBox = MediaBox(path) } }
