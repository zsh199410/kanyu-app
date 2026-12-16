import XCTest
@testable import Kanyu

/// Build 658 new-logic coverage: perf buffer, narrative term checks
/// (纳音/神煞/藏干), classics highlight/recent/books, report-image
/// history, Qwen plain errors/space preflight, contrast ratio.
/// Synthetic facts only; no engine rules re-derived.
final class ProfessionalBuild658Tests: XCTestCase {

    // MARK: KyPerf buffer

    func testPerfBufferCapsAndKeepsNewest() {
        var buffer: [KyPerf.Record] = []
        for i in 0..<5 {
            buffer = KyPerf.appending(
                KyPerf.Record(id: UUID(), point: .classicsSearch,
                              milliseconds: Double(i), count: i, date: Date()),
                to: buffer, limit: 3)
        }
        XCTAssertEqual(buffer.map(\.milliseconds), [2, 3, 4])
    }

    func testPerfRecordAfterMeasure() {
        KyPerf.clearRecords()
        _ = KyPerf.measure(.classicsSearch, count: { _ in 7 }) { 1 }
        let records = KyPerf.recentRecords()
        XCTAssertEqual(records.first?.point, .classicsSearch)
        XCTAssertEqual(records.first?.count, 7)
        KyPerf.clearRecords()
        XCTAssertTrue(KyPerf.recentRecords().isEmpty)
    }

    // MARK: Narrative contract 纳音/神煞/藏干

    private func draft(_ text: String) -> String {
        "{\"text\":\"\(text)\",\"evidenceIDs\":[\"f1\"]}"
    }
    private func facts(_ value: String) -> [LocalAIFact] {
        [LocalAIFact(id: "f1", title: "事实", value: value)]
    }

    func testNayinFabricationRejectedAndSupportedPasses() {
        let bad = ProfessionalNarrativeContract.validateDetailed(
            draft("日柱纳音海中金。"), facts: facts("四柱甲子"))
        guard case .rejected(let issues) = bad else { return XCTFail("应拦截") }
        XCTAssertTrue(issues.contains { $0.category == "纳音" && $0.term == "海中金" })
        let good = ProfessionalNarrativeContract.validateDetailed(
            draft("日柱纳音海中金。"), facts: facts("纳音海中金"))
        guard case .valid = good else { return XCTFail("事实源有纳音应放行") }
    }

    func testShenshaAliasAndNegationPass() {
        let alias = ProfessionalNarrativeContract.validateDetailed(
            draft("命带天乙贵人。"), facts: facts("神煞：天乙"))
        guard case .valid = alias else { return XCTFail("别名应放行") }
        let negated = ProfessionalNarrativeContract.validateDetailed(
            draft("未见驿马。"), facts: facts("四柱甲子"))
        guard case .valid = negated else { return XCTFail("否定句应放行") }
        let bad = ProfessionalNarrativeContract.validateDetailed(
            draft("命带华盖。"), facts: facts("四柱甲子"))
        guard case .rejected(let issues) = bad else { return XCTFail("应拦截") }
        XCTAssertTrue(issues.contains { $0.category == "神煞" && $0.term == "华盖" })
    }

    func testHiddenStemClaimChecks() {
        let bad = ProfessionalNarrativeContract.validateDetailed(
            draft("子藏癸水。"), facts: facts("四柱甲子"))
        guard case .rejected(let issues) = bad else { return XCTFail("应拦截") }
        XCTAssertTrue(issues.contains { $0.category == "藏干" })
        // 工作台格式「藏干癸」放行；原断言在事实源亦放行。
        let workbench = ProfessionalNarrativeContract.validateDetailed(
            draft("子藏癸水。"), facts: facts("年柱藏干癸"))
        guard case .valid = workbench else { return XCTFail("藏干记录应放行") }
        let negated = ProfessionalNarrativeContract.validateDetailed(
            draft("并非子藏癸。"), facts: facts("四柱甲子"))
        guard case .valid = negated else { return XCTFail("否定句应放行") }
    }

    // MARK: Classics highlight / recent / books

    func testHighlightSegmentsReconstructOriginal() {
        let text = "月令乃提纲之府，用神看月令。"
        let segments = ClassicRetrievalIndex.highlightSegments(text, query: "月令")
        XCTAssertEqual(segments.map(\.text).joined(), text)
        XCTAssertTrue(segments.contains { $0.highlighted && $0.text == "月令" })
        // 扩展词提纲亦高亮。
        XCTAssertTrue(segments.contains { $0.highlighted && $0.text == "提纲" })
        let none = ClassicRetrievalIndex.highlightSegments(text, query: "不存在词")
        XCTAssertEqual(none, [.init(text: text, highlighted: false)])
        XCTAssertTrue(ClassicRetrievalIndex.highlightSegments("", query: "月令").isEmpty)
    }

    func testRecentSearchesDedupCapAndEmpty() {
        var recent: [String] = []
        for q in ["月令", "用神", "月令", "  ", "格局"] {
            recent = ClassicRetrievalIndex.updatedRecentSearches(recent, adding: q, limit: 3)
        }
        XCTAssertEqual(recent, ["格局", "月令", "用神"])
    }

    func testBooksInOrder() {
        func entry(_ id: String, _ book: String) -> ClassicEvidenceEntry {
            ClassicEvidenceEntry(id: id, book: book, chapter: "c", source: "s",
                                 lineNumber: 1, original: "o", paraphrase: "p",
                                 note: "", sourceURL: "u")
        }
        XCTAssertEqual(ClassicRetrievalIndex.books(
            in: [entry("1", "滴天髓"), entry("2", "子平真诠"), entry("3", "滴天髓")]),
            ["滴天髓", "子平真诠"])
    }

    // MARK: Report image history

    func testReportImageHistoryCapsNewestFirst() {
        var history: [ReportImageHistoryEntry] = []
        for i in 1...7 {
            history = ReportImageHistoryEntry.appending(
                ReportImageHistoryEntry(date: Date(timeIntervalSince1970: Double(i)),
                                        pageCount: i, partCount: 1),
                to: history, limit: 5)
        }
        XCTAssertEqual(history.map(\.pageCount), [7, 6, 5, 4, 3])
    }

    // MARK: Qwen plain error / space

    func testQwenPlainErrorMapping() {
        XCTAssertTrue(QwenModelState.plainError("integrity check failed").contains("校验"))
        XCTAssertTrue(QwenModelState.plainError("space").contains("空间不够"))
        XCTAssertTrue(QwenModelState.plainError("network offline").contains("网络"))
        XCTAssertEqual(QwenModelState.plainError("未知错误xyz"), "未知错误xyz")
    }

    func testQwenSpaceSufficient() {
        XCTAssertNil(QwenModelState.spaceSufficient(free: nil, occupied: 0, expected: 100))
        XCTAssertEqual(QwenModelState.spaceSufficient(
            free: 601_000_000, occupied: 0, expected: 100_000_000), true)
        XCTAssertEqual(QwenModelState.spaceSufficient(
            free: 600_000_000, occupied: 0, expected: 100_000_000), false)
        // 已占部分抵扣剩余需求（续传）。
        XCTAssertEqual(QwenModelState.spaceSufficient(
            free: 550_000_000, occupied: 100_000_000, expected: 100_000_000), true)
    }

    // MARK: Contrast

    func testContrastRatioKnownPairs() {
        XCTAssertEqual(KyPerfPanelView.contrastRatio(fg: (0, 0, 0), bg: (1, 1, 1)),
                       21, accuracy: 0.01)
        XCTAssertEqual(KyPerfPanelView.contrastRatio(fg: (1, 1, 1), bg: (1, 1, 1)),
                       1, accuracy: 0.001)
    }
}
