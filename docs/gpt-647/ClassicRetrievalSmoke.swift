import Foundation

@main
struct ClassicRetrievalSmoke {
    static func row(_ id: String, _ original: String, _ paraphrase: String = "", _ chapter: String = "通论") -> ClassicEvidenceEntry {
        .init(id: id, book: "示例测试", chapter: chapter, source: "合成测试资料（非古籍引文）",
              lineNumber: 1, original: original, paraphrase: paraphrase, note: "", sourceURL: "")
    }

    static func main() {
        let a = row("a", "月令用神")
        let b = row("b", "其他", "月令用神")
        let c = row("c", "月令")
        let d = row("d", "月令用神")
        let entries = [d, b, c, a]
        precondition(ClassicRetrievalIndex.search("月令 用神", entries: entries).map(\.id) == ["a", "d", "b"])
        precondition(ClassicRetrievalIndex.search("月令用神", entries: entries, limit: 1) == [a])
        precondition(ClassicRetrievalIndex.search("不存在", entries: entries).isEmpty)
        precondition(ClassicRetrievalIndex.search("   ", entries: entries).isEmpty)
        precondition(ClassicRetrievalIndex.search("月令", entries: [a, a]).isEmpty)
        precondition(ClassicRetrievalIndex.search(String(repeating: "月", count: 300), entries: entries).isEmpty)
        precondition(ClassicRetrievalIndex.search("月令", entries: entries, limit: 0).isEmpty)
        precondition(ClassicRetrievalIndex.search("月令", entries: entries).first?.original == a.original)
        print("PASS 8 independent retrieval smoke assertions")
    }
}
