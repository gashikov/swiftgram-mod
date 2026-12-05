import Foundation
struct Gift: Equatable { let id: Int64; let slug: String }
let plush = Gift(id: 1, slug: "PlushPepe-1")
let other = Gift(id: 2, slug: "Duck-2")
precondition(qrStudioMergeUniqueGifts([], [plush, other], id: { $0.id }, slug: { $0.slug }) == [plush, other])
let server = Gift(id: 1, slug: "PlushPepe-1")
let duplicateSlug = Gift(id: 3, slug: "plushpepe-1")
let duplicateId = Gift(id: 1, slug: "Something-3")
let merged = qrStudioMergeUniqueGifts([server], [duplicateSlug, other, duplicateId, other], id: { $0.id }, slug: { $0.slug })
precondition(merged == [server, other])
print("QR merge logic passed: local-only list, ID/slug deduplication and server-first order. UI and network are not tested.")
