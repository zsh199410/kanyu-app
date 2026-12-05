import Foundation
@main struct Check {
    static func main() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let s = XLDataStore(root: root)
        var n = 0
        func check(_ ok: Bool) { precondition(ok, "case \(n + 1)"); n += 1 }
        func reject(_ job: () async throws -> Void) async { do { try await job(); preconditionFailure("expected rejection") } catch { n += 1 } }
        check(try await s.profiles().isEmpty)
        let a = try await s.createProfile(name: "甲"), b = try await s.createProfile(name: "乙")
        check(a.id != b.id)
        check(try await s.profiles().count == 2)
        await reject { _ = try await s.createProfile(name: " ") }
        await reject { _ = try await s.history(owner: UUID()) }
        let row = XLHistoryRecord(id: UUID(), owner: a.id, createdAt: Date(), question: "五行", answer: "资料说明", provider: "system", sourceIDs: ["book:1"])
        try await s.append(row, owner: a.id)
        check(try await s.history(owner: a.id).first?.id == row.id)
        check(try await s.history(owner: b.id).isEmpty)
        await reject { try await s.append(row, owner: b.id) }
        await reject { try await s.append(row, owner: a.id) }
        let reopened = XLDataStore(root: root)
        check(try await reopened.history(owner: a.id).count == 1)
        try await reopened.removeRecord(id: row.id, owner: b.id)
        check(try await reopened.history(owner: a.id).count == 1)
        try await reopened.removeRecord(id: row.id, owner: a.id)
        check(try await reopened.history(owner: a.id).isEmpty)
        try await reopened.append(row, owner: a.id)
        try await reopened.clearHistory(owner: a.id)
        check(try await reopened.history(owner: a.id).isEmpty)
        let entries = [XLSource(id: "book:1", title: "五行", excerpt: "木火土金水"), XLSource(id: "book:2", title: "历法", excerpt: "日历")]
        check(try await reopened.replaceLibrary(data: JSONEncoder().encode(entries)) == 2)
        check(try await reopened.searchLibrary(query: "五行").map(\.id) == ["book:1"])
        await reject { _ = try await reopened.replaceLibrary(data: JSONEncoder().encode([entries[0], entries[0]])) }
        check(try await reopened.library().count == 2)
        await reject { _ = try await reopened.replaceLibrary(data: Data("bad".utf8)) }
        check(try await reopened.library().count == 2)
        try await reopened.clearLibrary()
        check(try await reopened.library().isEmpty)
        let path = root.appendingPathComponent("history-" + a.id.uuidString + ".json")
        try Data("broken".utf8).write(to: path)
        await reject { _ = try await reopened.history(owner: a.id) }
        await reject { try await reopened.append(row, owner: a.id) }
        check(try Data(contentsOf: path) == Data("broken".utf8))
        try await reopened.clearHistory(owner: a.id)
        check(try await reopened.history(owner: a.id).isEmpty)
        print("\(n)/\(n) data store checks passed")
    }
}
