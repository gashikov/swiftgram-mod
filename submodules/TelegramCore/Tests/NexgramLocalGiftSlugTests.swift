import XCTest
@testable import TelegramCore

final class NexgramLocalGiftSlugTests: XCTestCase {
    func testValidSlugsAndLinks() {
        XCTAssertEqual(nexgramLocalGiftSlug(from: "PlushPepe-1"), "PlushPepe-1")
        XCTAssertEqual(nexgramLocalGiftSlug(from: " https://t.me/nft/PlushPepe-1 "), "PlushPepe-1")
        XCTAssertEqual(nexgramLocalGiftSlug(from: "t.me/nft/PlushPepe-2"), "PlushPepe-2")
        XCTAssertEqual(nexgramLocalGiftSlug(from: "https://T.ME/nft/PlushPepe-123"), "PlushPepe-123")
    }

    func testRejectsWrongOrAmbiguousLinks() {
        XCTAssertNil(nexgramLocalGiftSlug(from: "http://t.me/nft/PlushPepe-1"))
        XCTAssertNil(nexgramLocalGiftSlug(from: "https://t.me.evil.example/nft/PlushPepe-1"))
        XCTAssertNil(nexgramLocalGiftSlug(from: "https://t.me@evil.example/nft/PlushPepe-1"))
        XCTAssertNil(nexgramLocalGiftSlug(from: "https://t.me:443/nft/PlushPepe-1"))
        XCTAssertNil(nexgramLocalGiftSlug(from: "https://t.me/nft/PlushPepe-1?gift=2"))
        XCTAssertNil(nexgramLocalGiftSlug(from: "https://t.me/nft/PlushPepe-1#anything"))
        XCTAssertNil(nexgramLocalGiftSlug(from: "https://t.me/nft/PlushPepe%2D1"))
        XCTAssertNil(nexgramLocalGiftSlug(from: "https://t.me/nft/PlushPepe-1/other"))
        XCTAssertNil(nexgramLocalGiftSlug(from: "https://t.me/nft/PlushPepe-1/"))
    }

    func testRejectsInvalidSlug() {
        XCTAssertNil(nexgramLocalGiftSlug(from: ""))
        XCTAssertNil(nexgramLocalGiftSlug(from: "PlushPepe"))
        XCTAssertNil(nexgramLocalGiftSlug(from: "PlushPepe-"))
        XCTAssertNil(nexgramLocalGiftSlug(from: "-1"))
        XCTAssertNil(nexgramLocalGiftSlug(from: "PlushPepe-one"))
        XCTAssertNil(nexgramLocalGiftSlug(from: "Подарок-1"))
        XCTAssertNil(nexgramLocalGiftSlug(from: String(repeating: "A", count: 129) + "-1"))
    }
}
