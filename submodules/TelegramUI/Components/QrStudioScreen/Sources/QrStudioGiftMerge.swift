import Foundation

/// Preserve server ordering while rejecting duplicate IDs or case-insensitive slugs.
func qrStudioMergeUniqueGifts<T>(_ server: [T], _ local: [T], id: (T) -> Int64, slug: (T) -> String) -> [T] {
    var result: [T] = []
    var ids = Set<Int64>()
    var slugs = Set<String>()
    for gift in server + local {
        let giftId = id(gift)
        let giftSlug = slug(gift).lowercased()
        if ids.contains(giftId) || slugs.contains(giftSlug) { continue }
        ids.insert(giftId)
        slugs.insert(giftSlug)
        result.append(gift)
    }
    return result
}
