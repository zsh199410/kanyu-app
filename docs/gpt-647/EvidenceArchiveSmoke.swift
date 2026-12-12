import Foundation

@main
struct EvidenceArchiveSmoke {
    static func main() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let archive = EvidenceReportArchive(root: root)
        let a = UUID(), b = UUID()
        let pdf = Data("%PDF-1.4\nsynthetic fixture\n%%EOF".utf8)
        let empty = try archive.scan(scope: .all)
        precondition(empty.isEmpty)
        let first = try archive.save(pdf: pdf, title: "同名资料", ownerID: a)
        let second = try archive.save(pdf: pdf, title: "同名资料", ownerID: b)
        let third = try archive.save(pdf: pdf, title: "古籍资料", ownerID: nil)
        let all = try archive.scan(scope: .all)
        precondition(Set(all.map(\.id)) == Set([first.id, second.id, third.id]))
        let onlyA = try archive.scan(scope: .owner(a))
        precondition(onlyA.map(\.id) == [first.id])
        let onlyB = try archive.scan(scope: .owner(b))
        precondition(onlyB.map(\.id) == [second.id])
        let unassigned = try archive.scan(scope: .unassigned)
        precondition(unassigned.map(\.id) == [third.id])
        let bytes = try Data(contentsOf: first.pdfURL)
        precondition(bytes == pdf)
        precondition(first.pdfURL.lastPathComponent == "report.pdf")
        do { _ = try archive.save(pdf: Data("invalid".utf8), title: "错误", ownerID: nil); fatalError("invalid accepted") }
        catch EvidenceReportArchive.Failure.invalidInput {}
        do { _ = try archive.save(pdf: pdf, title: " ", ownerID: nil); fatalError("empty accepted") }
        catch EvidenceReportArchive.Failure.invalidInput {}
        try Data("wrong".utf8).write(to: first.pdfURL)
        let corrupted = try archive.scan(scope: .owner(a))
        precondition(corrupted.isEmpty)
        let remaining = try archive.scan(scope: .all)
        precondition(remaining.count == 2)
        print("PASS 11 archive smoke assertions (synthetic PDF header fixture; not PDF rendering)")
    }
}
