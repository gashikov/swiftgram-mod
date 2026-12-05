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

/// Put decorations strictly above/below the card, never in the code or quiet zone.
func qrStudioPinnedGiftFrame(index: Int, cardSize: CGSize) -> CGRect {
    let side = floor(max(0.0, min(32.0, (cardSize.width - 8.0) / 3.0)))
    let x = (cardSize.width - side * 3.0 - 8.0) / 2.0 + CGFloat(index % 3) * (side + 4.0)
    let y = index < 3 ? -side - 4.0 : cardSize.height + 4.0
    return CGRect(x: x, y: y, width: side, height: side)
}
