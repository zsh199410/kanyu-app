import XCTest
@testable import XuanliEngineering
final class AIContractsTests: XCTestCase {
    func testEndpoint() throws {
        XCTAssertEqual(try XLEndpoint("https://nas.example/v1").chat.absoluteString, "https://nas.example/v1/chat/completions")
        for invalid in ["http://192.168.1.2/v1", "https://user:secret@nas.example/v1", "file:///tmp", "https://nas.example/v1?a=1", "https://nas.example/v1#x"] {
            XCTAssertThrowsError(try XLEndpoint(invalid))
        }
    }
    func testSSE() throws {
        var p = XLSSEParser()
        XCTAssertEqual(try p.push(": heartbeat"), .ignore)
        XCTAssertEqual(try p.push("data: {\"choices\":[{\"index\":0,\"delta\":{\"content\":\"甲\"}}]}"), .ignore)
        XCTAssertEqual(try p.push(""), .text("甲"))
        XCTAssertEqual(try p.push("data: [DONE]"), .ignore)
        XCTAssertEqual(try p.push(""), .end)
        XCTAssertEqual(try p.push("data: not json"), .ignore)
        XCTAssertThrowsError(try p.push(""))
    }
    func testKnowledgeAndPrompt() throws {
        let index = XLKnowledgeIndex(entries: [
            XLSource(id:"a",title:"五行",excerpt:"木火土金水"),
            XLSource(id:"b",title:"日历",excerpt:"公历")
        ])
        XCTAssertEqual(index.search("五行").map(\.id), ["a"])
        XCTAssertTrue(try XLPrompt.build(question:"解释五行", chart:nil, sources:[]).contains("未提供"))
        XCTAssertThrowsError(try XLPrompt.build(question:" ", chart:nil, sources:[]))
    }
}
