import XCTest
@testable import XuanliEngineering

final class XLRangeContractTests: XCTestCase {
    func testHashAndIdentity() {
        XCTAssertTrue(XLRangeContract.validDigest(String(repeating: "A", count: 64)))
        XCTAssertFalse(XLRangeContract.validDigest(String(repeating: "g", count: 64)))
        XCTAssertFalse(XLRangeContract.validDigest(String(repeating: "Ａ", count: 64)))
        XCTAssertEqual(XLRangeContract.strongETag("\"abc\""), "\"abc\"")
        XCTAssertNil(XLRangeContract.strongETag("W/\"abc\""))
        XCTAssertNil(XLRangeContract.strongETag("\"a\nb\""))
    }
    func testRange() {
        XCTAssertEqual(XLRangeContract.requestEnd(offset: 0, total: 10_000_000), 4194303)
        XCTAssertEqual(XLRangeContract.requestEnd(offset: 9_000_000, total: 10_000_000), 9999999)
        XCTAssertNil(XLRangeContract.requestEnd(offset: 10, total: 10))
        XCTAssertNil(XLRangeContract.requestEnd(offset: 0, total: Int64.max))
        XCTAssertTrue(XLRangeContract.matches("bytes 0-4/5", start: 0, end: 4, total: 5))
        XCTAssertFalse(XLRangeContract.matches("bytes 0-4/*", start: 0, end: 4, total: 5))
    }
    func testSpecRejectsUnsafeURLs() throws {
        let digest = String(repeating: "a", count: 64)
        XCTAssertNoThrow(try XLDownloadSpec(address: "https://nas.example/model.gguf", bytes: 100, digest: digest, license: "test"))
        for bad in ["http://nas.example/model.gguf", "https://nas.example/model.gguf?token=x", "https://u:p@nas.example/model.gguf"] {
            XCTAssertThrowsError(try XLDownloadSpec(address: bad, bytes: 100, digest: digest, license: "test"))
        }
    }
}
