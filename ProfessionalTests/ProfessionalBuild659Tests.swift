import XCTest
@testable import Kanyu

/// Build 659 new-logic coverage: classics favorites/export/variants,
/// narrative year-age reconciliation, archive category stats, perf
/// slow thresholds/export, Qwen inference history, backup check history.
/// Synthetic facts only; no engine rules re-derived.
final class ProfessionalBuild659Tests: XCTestCase {

    // MARK: Classics favorites / export / variants

    func testFavoritesToggleAndCap() {
        var favorites: [String] = []
        favorites = ClassicRetrievalIndex.toggledFavorites(favorites, id: "a")
        favorites = ClassicRetrievalIndex.toggledFavorites(favorites, id: "b")
        XCTAssertEqual(favorites, ["b", "a"])
        favorites = ClassicRetrievalIndex.toggledFavorites(favorites, id: "a")
        XCTAssertEqual(favorites, ["b"])
        let capped = ClassicRetrievalIndex.toggledFavorites(
            (0..<50).map { "id\($0)" }, id: "new")
        XCTAssertEqual(capped.count, 50)
        XCTAssertEqual(capped.first, "new")
    }

    private func entry(id: String = "e1") -> ClassicEvidenceEntry {
        ClassicEvidenceEntry(id: id, book: "子平真诠", chapter: "論用神",
                             source: "底本", lineNumber: 3, original: "用神專求月令",
                             paraphrase: "白话", note: "", sourceURL: "https://example.invalid")
    }

    func testClassicsExportText() {
        let text = ClassicRetrievalIndex.exportText(
            query: "用神", entries: [entry()], totalCount: 9)
        XCTAssertTrue(text.contains("命中共 9 条，导出 1 条"))
        XCTAssertTrue(text.contains("原文：用神專求月令"))
        XCTAssertTrue(text.contains("校勘：本库未记录异文"))
    }

    func testVariantExpansion() {
        XCTAssertTrue(ClassicRetrievalIndex.expandedTerms(["七杀"]).contains("七殺"))
        XCTAssertTrue(ClassicRetrievalIndex.expandedTerms(["正財"]).contains("正财"))
        let outcome = ClassicRetrievalIndex.searchDetailed(
            "七杀", entries: [ClassicEvidenceEntry(
                id: "e2", book: "子平真诠", chapter: "論七殺", source: "底本",
                lineNumber: 1, original: "七殺有制", paraphrase: "", note: "",
                sourceURL: "")])
        XCTAssertEqual(outcome.totalCount, 1)
    }

    // MARK: Narrative year / age reconciliation

    private func draft(_ text: String) -> String {
        "{\"text\":\"\(text)\",\"evidenceIDs\":[\"f1\"]}"
    }
    private func facts(_ value: String) -> [LocalAIFact] {
        [LocalAIFact(id: "f1", title: "事实", value: value)]
    }

    func testYearGanzhiMismatchRejected() {
        let bad = ProfessionalNarrativeContract.validateDetailed(
            draft("2027年丁未流年。"), facts: facts("2027年流年丁未"))
        guard case .valid = bad else { return XCTFail("组合在事实源应放行") }
        let wrong = ProfessionalNarrativeContract.validateDetailed(
            draft("2027年戊申流年。"), facts: facts("2027年流年丁未，戊申为大运"))
        guard case .rejected(let issues) = wrong else { return XCTFail("应拦截") }
        XCTAssertTrue(issues.contains { $0.category == "流年" })
    }

    func testYearNotInFactsNotDoubleReported() {
        // 年份不在事实源：数字检查已报，流年检查不重复。
        let result = ProfessionalNarrativeContract.validateDetailed(
            draft("2031年辛亥。"), facts: facts("流年辛亥"))
        guard case .rejected(let issues) = result else { return XCTFail("应拦截") }
        XCTAssertFalse(issues.contains { $0.category == "流年" })
    }

    func testAgeKindMismatchRejected() {
        let wrong = ProfessionalNarrativeContract.validateDetailed(
            draft("虚岁30。"), facts: facts("周岁30"))
        guard case .rejected(let issues) = wrong else { return XCTFail("应拦截") }
        XCTAssertTrue(issues.contains { $0.category == "年龄" && $0.term == "虚岁30" })
        let good = ProfessionalNarrativeContract.validateDetailed(
            draft("虚岁30。"), facts: facts("虚岁30，周岁29"))
        guard case .valid = good else { return XCTFail("同口径在事实源应放行") }
    }

    // MARK: Archive category stats

    func testArchiveCategoryCounts() {
        let counts = EvidenceReportArchiveView.categoryCounts(
            titles: ["八字证据", "紫微证据", "奇门双局", "古籍检索", "随手记", "八字二"])
        XCTAssertEqual(counts.first { $0.0 == "八字" }?.1, 2)
        XCTAssertEqual(counts.first { $0.0 == "其他" }?.1, 1)
        XCTAssertTrue(EvidenceReportArchiveView.categoryCounts(titles: []).isEmpty)
    }

    // MARK: Perf slow thresholds / export

    func testPerfSlowAndExport() {
        let slow = KyPerf.Record(id: UUID(), point: .classicsSearch,
                                 milliseconds: 900, count: 3, date: Date())
        let fast = KyPerf.Record(id: UUID(), point: .classicsSearch,
                                 milliseconds: 10, count: nil, date: Date())
        XCTAssertTrue(KyPerf.isSlow(slow))
        XCTAssertFalse(KyPerf.isSlow(fast))
        let text = KyPerf.exportText(records: [slow, fast])
        XCTAssertTrue(text.contains("偏慢"))
        XCTAssertTrue(text.contains("count=3"))
        XCTAssertFalse(text.contains("检索词："))
    }

    // MARK: Qwen inference history

    func testInferenceHistoryCap() {
        var history: [QwenModelState.InferenceRecord] = []
        for i in 0..<7 {
            history = QwenModelState.appendingInference(
                QwenModelState.InferenceRecord(date: Date(), seconds: Double(i),
                                               outputChars: i * 10),
                to: history)
        }
        XCTAssertEqual(history.count, 5)
        XCTAssertEqual(history.first?.outputChars, 60)
    }

    // MARK: Backup check history

    func testBackupDaysSinceLastPass() {
        let now = Date()
        let history = [
            BackupSelfCheckView.CheckRecord(
                date: now.addingTimeInterval(-3600), passed: false, fileCount: 0),
            BackupSelfCheckView.CheckRecord(
                date: now.addingTimeInterval(-3 * 86_400), passed: true, fileCount: 9),
        ]
        XCTAssertEqual(BackupSelfCheckView.daysSinceLastPass(history: history, now: now), 3)
        XCTAssertNil(BackupSelfCheckView.daysSinceLastPass(history: [], now: now))
        let capped = BackupSelfCheckView.CheckRecord.appending(
            BackupSelfCheckView.CheckRecord(date: now, passed: true, fileCount: 1),
            to: (0..<5).map { _ in
                BackupSelfCheckView.CheckRecord(date: now, passed: false, fileCount: 0)
            })
        XCTAssertEqual(capped.count, 5)
        XCTAssertTrue(capped.first?.passed == true)
    }
}
