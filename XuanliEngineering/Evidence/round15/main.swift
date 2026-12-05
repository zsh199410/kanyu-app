import Foundation
var checks = 0
func check(_ ok: Bool) { precondition(ok); checks += 1 }
func rejects(_ f: () throws -> Void) { do { try f(); preconditionFailure("expected rejection") } catch { checks += 1 } }
check(try XLEndpoint("https://nas.example/v1").chat.absoluteString == "https://nas.example/v1/chat/completions")
for v in ["http://192.168.1.2/v1", "https://user:secret@nas.example/v1", "file:///tmp", "https://nas.example/v1?a=1", "https://nas.example/v1#x"] { rejects { _ = try XLEndpoint(v) } }
var p = XLSSEParser()
check(try p.push(": heartbeat") == .ignore)
check(try p.push("data: {\"choices\":[{\"index\":0,\"delta\":{\"content\":\"甲\"}}]}") == .ignore)
check(try p.push("") == .text("甲"))
check(try p.push("data: [DONE]") == .ignore)
check(try p.push("") == .end)
check(try p.push("data: not json") == .ignore)
rejects { _ = try p.push("") }
let index = XLKnowledgeIndex(entries:[XLSource(id:"a",title:"五行",excerpt:"木火土金水"),XLSource(id:"b",title:"日历",excerpt:"公历")])
check(index.search("五行").map(\.id) == ["a"])
check(index.search("",limit:4).isEmpty)
check(index.search("五行",limit:0).isEmpty)
check(try XLPrompt.build(question:"解释五行",chart:nil,sources:[]).contains("未提供"))
rejects { _ = try XLPrompt.build(question:" ",chart:nil,sources:[]) }
print("\(checks)/\(checks) checks passed")
