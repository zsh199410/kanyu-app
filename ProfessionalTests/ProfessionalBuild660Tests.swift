import XCTest
@testable import Kanyu

/// Build 660 new-logic coverage: classics favorites export / reading
/// history, narrative dayun & palace-star combination reconciliation,
/// archive highlight / batch-delete safety, perf trend, Qwen queue text,
/// contrast verdict, backup naming note, workbench recent entries.
/// Synthetic facts only; no engine rules re-derived.
final class ProfessionalBuild660Tests: XCTestCase {

    // MARK: Classics favorites export / reading history

    private func entry(id: String) -> ClassicEvidenceEntry {
        ClassicEvidenceEntry(id: id, book: "子平真诠", chapter: "論用神",
                             source: "底本", lineNumber: 3, original: "用神專求月令",
                             paraphrase: "白话", note: "", sourceURL: "")
    }

    func testFavoritesExportOrderAndMissing() {
        let text = ClassicRetrievalIndex.favoritesExportText(
            favoriteIDs: ["b", "gone", "a"],
            entries: [entry(id: "a"), entry(id: "b")])
        XCTAssertTrue(text.contains("收藏共 3 条，导出 2 条"))
        XCTAssertTrue(text.contains("1 条不在当前本地库，未导出"))
        XCTAssertTrue(text.contains("原文：用神專求月令"))
        let empty = ClassicRetrievalIndex.favoritesExportText(
            favoriteIDs: [], entries: [entry(id: "a")])
        XCTAssertTrue(empty.contains("收藏共 0 条，导出 0 条"))
    }

    func testReadingHistoryCapAndDedup() {
        var history: [String] = []
        for i in 0..<25 {
            history = ClassicRetrievalIndex.updatedReadingHistory(
                history, adding: "id\(i)")
        }
        XCTAssertEqual(history.count, 20)
        XCTAssertEqual(history.first, "id24")
        history = ClassicRetrievalIndex.updatedReadingHistory(history, adding: "id10")
        XCTAssertEqual(history.first, "id10")
        XCTAssertEqual(history.filter { $0 == "id10" }.count, 1)
        XCTAssertEqual(ClassicRetrievalIndex.updatedReadingHistory(
            history, adding: ""), history)
    }

    // MARK: Narrative combination reconciliation

    private func draft(_ text: String) -> String {
        "{\"text\":\"\(text)\",\"evidenceIDs\":[\"f1\"]}"
    }
    private func facts(_ value: String) -> [LocalAIFact] {
        [LocalAIFact(id: "f1", title: "事实", value: value)]
    }

    func testDayunGanzhiMismatchRejected() {
        // 干支在事实源出现（作流年），但安成大运须拦截。
        let wrong = ProfessionalNarrativeContract.validateDetailed(
            draft("大运戊申。"),
            facts: facts("大运丁未\n2027年戊申"))
        guard case .rejected(let issues) = wrong else { return XCTFail("应拦截") }
        XCTAssertTrue(issues.contains { $0.category == "大运" })
        let good = ProfessionalNarrativeContract.validateDetailed(
            draft("大运丁未。"),
            facts: facts("大运丁未\n2027年戊申"))
        guard case .valid = good else { return XCTFail("同行组合在事实源应放行") }
    }

    func testDayunNotCheckedWithoutDayunFacts() {
        // 事实源无「大运」资料时不查组合（干支本身在引用中）。
        let result = ProfessionalNarrativeContract.validateDetailed(
            draft("大运戊申。"), facts: facts("戊申"))
        guard case .valid = result else { return XCTFail("无大运资料不拦截") }
    }

    func testPalaceStarMismatchRejected() {
        let wrong = ProfessionalNarrativeContract.validateDetailed(
            draft("命宫紫微。"),
            facts: facts("命宫天府\n财帛宫紫微"))
        guard case .rejected(let issues) = wrong else { return XCTFail("应拦截") }
        XCTAssertTrue(issues.contains { $0.category == "宫位星曜" })
        let good = ProfessionalNarrativeContract.validateDetailed(
            draft("紫微在财帛宫。"),
            facts: facts("命宫天府\n财帛宫紫微"))
        guard case .valid = good else { return XCTFail("同行组合在事实源应放行") }
        let negated = ProfessionalNarrativeContract.validateDetailed(
            draft("未见命宫紫微。"),
            facts: facts("命宫天府\n财帛宫紫微"))
        guard case .valid = negated else { return XCTFail("否定句应放行") }
    }

    // MARK: Archive highlight / batch-delete safety

    func testArchiveHighlightAndDeleteSafety() {
        let segments = EvidenceReportArchiveView.highlightSegments(
            "八字专业证据", query: "八字")
        XCTAssertEqual(segments.map(\.text).joined(), "八字专业证据")
        XCTAssertTrue(segments.first?.highlighted == true)
        let id = UUID()
        XCTAssertTrue(EvidenceReportArchiveView.isSafeArchiveFolder(
            folderName: id.uuidString, recordID: id))
        XCTAssertFalse(EvidenceReportArchiveView.isSafeArchiveFolder(
            folderName: UUID().uuidString, recordID: id))
        XCTAssertFalse(EvidenceReportArchiveView.isSafeArchiveFolder(
            folderName: "..", recordID: id))
    }

    // MARK: Perf trend

    func testPerfTrendValuesAndNormalization() {
        func record(_ ms: Double, _ point: KyPerf.Point = .classicsSearch) -> KyPerf.Record {
            KyPerf.Record(id: UUID(), point: point, milliseconds: ms,
                          count: nil, date: Date())
        }
        // 入参新到旧：30, 20, 10（另有其他打点混入）。
        let records = [record(30), record(99, .launch), record(20), record(10)]
        XCTAssertEqual(KyPerf.trendValues(records: records, point: .classicsSearch),
                       [10, 20, 30])
        XCTAssertEqual(KyPerf.trendValues(records: records, point: .classicsSearch,
                                          limit: 2), [20, 30])
        XCTAssertEqual(KyPerf.normalizedTrend([10, 20, 40]), [0.25, 0.5, 1])
        XCTAssertEqual(KyPerf.normalizedTrend([0, 0]), [0, 0])
        XCTAssertTrue(KyPerf.normalizedTrend([]).isEmpty)
    }

    // MARK: Qwen queue / contrast verdict

    func testQueueTextAndContrastVerdict() {
        XCTAssertEqual(QwenModelState.queueText(inferring: false, waiting: 0), "空闲")
        XCTAssertTrue(QwenModelState.queueText(inferring: true, waiting: 0)
            .contains("推理中"))
        XCTAssertTrue(QwenModelState.queueText(inferring: true, waiting: 2)
            .contains("2 个请求"))
        XCTAssertEqual(KyPerfPanelView.contrastVerdict(4.5), "✓")
        XCTAssertEqual(KyPerfPanelView.contrastVerdict(3.2), "（仅大字）")
        XCTAssertEqual(KyPerfPanelView.contrastVerdict(2.9), "（偏低）")
    }

    // MARK: Backup naming note

    func testBackupNamingNote() {
        let good = "Kanyu-Backup-2026-12-16-\(UUID().uuidString).zip"
        XCTAssertEqual(BackupSelfCheckView.namingNote(fileName: good), "")
        XCTAssertTrue(BackupSelfCheckView.namingNote(fileName: "我的备份.zip")
            .contains("Kanyu-Backup-"))
        XCTAssertTrue(BackupSelfCheckView.namingNote(fileName: "Kanyu-Backup-旧.zip")
            .contains("缺少日期或完整 UUID"))
        XCTAssertTrue(BackupSelfCheckView.namingNote(fileName: "backup.tar")
            .contains("不是 .zip 结尾"))
    }

    // MARK: Workbench recent entries

    func testWorkbenchRecentEntries() {
        var recent: [String] = []
        for id in ["qimen", "classics", "qimen", "perf", "archive", "three"] {
            recent = ProfessionalWorkbenchView.updatedRecentEntries(recent, adding: id)
        }
        XCTAssertEqual(recent, ["three", "archive", "perf", "classics"])
        XCTAssertEqual(ProfessionalWorkbenchView.updatedRecentEntries(
            recent, adding: "unknown"), recent)
    }
}
