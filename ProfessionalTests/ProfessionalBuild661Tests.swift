import XCTest
@testable import Kanyu

/// Build 661 new-logic coverage: classics unread favorites / reading
/// export, narrative transformation combination reconciliation, archive
/// sorting, perf stats, Qwen history stats, contrast export, backup
/// history summary/export, workbench visible recent entries.
/// Synthetic facts only; no engine rules re-derived.
final class ProfessionalBuild661Tests: XCTestCase {

    // MARK: Classics unread favorites / reading export

    private func entry(id: String) -> ClassicEvidenceEntry {
        ClassicEvidenceEntry(id: id, book: "子平真诠", chapter: "論用神",
                             source: "底本", lineNumber: 3, original: "用神專求月令",
                             paraphrase: "白话", note: "", sourceURL: "")
    }

    func testUnreadFavorites() {
        XCTAssertEqual(
            ClassicRetrievalIndex.unreadFavoriteIDs(
                favoriteIDs: ["a", "b", "c"], readingIDs: ["b"]),
            ["a", "c"])
        XCTAssertEqual(
            ClassicRetrievalIndex.unreadFavoriteIDs(
                favoriteIDs: [], readingIDs: ["a"]), [])
        XCTAssertEqual(
            ClassicRetrievalIndex.unreadFavoriteIDs(
                favoriteIDs: ["a"], readingIDs: ["a"]), [])
    }

    func testReadingExportOrderAndMissing() {
        let text = ClassicRetrievalIndex.readingExportText(
            readingIDs: ["b", "gone", "a"],
            entries: [entry(id: "a"), entry(id: "b")])
        XCTAssertTrue(text.contains("最近阅读共 3 条，导出 2 条"))
        XCTAssertTrue(text.contains("1 条不在当前本地库，未导出"))
        let empty = ClassicRetrievalIndex.readingExportText(
            readingIDs: [], entries: [entry(id: "a")])
        XCTAssertTrue(empty.contains("最近阅读共 0 条，导出 0 条"))
    }

    // MARK: Narrative transformation reconciliation

    private func draft(_ text: String) -> String {
        "{\"text\":\"\(text)\",\"evidenceIDs\":[\"f1\"]}"
    }
    private func facts(_ value: String) -> [LocalAIFact] {
        [LocalAIFact(id: "f1", title: "事实", value: value)]
    }

    func testTransformationMismatchRejected() {
        // 化忌在事实源出现（属廉贞），安到太阳须拦截。
        let wrong = ProfessionalNarrativeContract.validateDetailed(
            draft("太阳化忌。"),
            facts: facts("廉贞化忌\n太阳在命宫"))
        guard case .rejected(let issues) = wrong else {
            return XCTFail("应拦截")
        }
        XCTAssertTrue(issues.contains { $0.category == "四化" })
    }

    func testTransformationMatchAndNegationPass() {
        let ok = ProfessionalNarrativeContract.validateDetailed(
            draft("廉贞化忌。"),
            facts: facts("廉贞化忌"))
        guard case .valid = ok else { return XCTFail("组合在事实源应放行") }
        let negated = ProfessionalNarrativeContract.validateDetailed(
            draft("未见太阳化忌。"),
            facts: facts("廉贞化忌"))
        guard case .valid = negated else { return XCTFail("否定句应放行") }
    }

    func testTransformationNoFactsNotChecked() {
        // 事实源无四化资料：不查（星曜本身另有检查口径）。
        let result = ProfessionalNarrativeContract.validateDetailed(
            draft("太阳化忌。"),
            facts: facts("太阳在命宫"))
        if case .rejected(let issues) = result {
            XCTAssertFalse(issues.contains { $0.category == "四化" })
        }
    }

    // MARK: Archive sorting

    func testArchiveSortModes() {
        let old = (title: "乙报告", date: Date(timeIntervalSince1970: 100))
        let new = (title: "甲报告", date: Date(timeIntervalSince1970: 200))
        XCTAssertTrue(EvidenceReportArchiveView.isOrderedBefore(
            new, old, mode: .newest))
        XCTAssertFalse(EvidenceReportArchiveView.isOrderedBefore(
            old, new, mode: .newest))
        XCTAssertTrue(EvidenceReportArchiveView.isOrderedBefore(
            old, new, mode: .oldest))
        XCTAssertTrue(EvidenceReportArchiveView.isOrderedBefore(
            new, old, mode: .title))
        // 同刻以标题兜底，序稳定。
        let sameA = (title: "甲", date: Date(timeIntervalSince1970: 100))
        let sameB = (title: "乙", date: Date(timeIntervalSince1970: 100))
        XCTAssertTrue(EvidenceReportArchiveView.isOrderedBefore(
            sameA, sameB, mode: .newest))
    }

    // MARK: Perf stats

    func testPerfStats() {
        func record(_ ms: Double) -> KyPerf.Record {
            KyPerf.Record(id: UUID(), point: .classicsSearch,
                          milliseconds: ms, count: nil, date: Date())
        }
        let stats = KyPerf.stats(
            records: [record(100), record(200), record(900), record(300)],
            point: .classicsSearch)
        XCTAssertEqual(stats?.count, 4)
        XCTAssertEqual(stats?.averageMs ?? 0, 375, accuracy: 0.001)
        XCTAssertEqual(stats?.slowestMs ?? 0, 900, accuracy: 0.001)
        XCTAssertEqual(stats?.medianMs ?? 0, 250, accuracy: 0.001)
        // 检索慢阈值 300ms：900 一次偏慢，300 本身不算。
        XCTAssertEqual(stats?.slowCount, 1)
        XCTAssertNil(KyPerf.stats(records: [], point: .launch))
    }

    // MARK: Qwen history stats

    func testQwenHistoryStats() {
        let history = [
            QwenModelState.InferenceRecord(
                date: Date(), seconds: 10, outputChars: 100),
            QwenModelState.InferenceRecord(
                date: Date(), seconds: 30, outputChars: 200),
        ]
        let stats = QwenModelState.historyStats(history)
        XCTAssertEqual(stats?.count, 2)
        XCTAssertEqual(stats?.averageSeconds ?? 0, 20, accuracy: 0.001)
        XCTAssertEqual(stats?.charsPerSecond ?? 0, 7.5, accuracy: 0.001)
        XCTAssertNil(QwenModelState.historyStats([]))
        XCTAssertNil(QwenModelState.historyStats([
            QwenModelState.InferenceRecord(
                date: Date(), seconds: 0, outputChars: 10)]))
    }

    // MARK: Contrast export

    func testContrastExportText() {
        let text = KyPerfPanelView.contrastExportText(sections: [
            ("浅色（当前）", [("正文墨色 / 纸面", 12.0), ("次要文字 / 纸面", nil)]),
        ])
        XCTAssertTrue(text.contains("浅色（当前）"))
        XCTAssertTrue(text.contains("正文墨色 / 纸面：12.00 : 1✓"))
        XCTAssertTrue(text.contains("次要文字 / 纸面：无法解析"))
    }

    // MARK: Backup history summary / export

    func testBackupHistorySummaryAndExport() {
        let history = [
            BackupSelfCheckView.CheckRecord(
                date: Date(), passed: true, fileCount: 12),
            BackupSelfCheckView.CheckRecord(
                date: Date(), passed: false, fileCount: 0),
        ]
        let summary = BackupSelfCheckView.historySummaryText(history: history)
        XCTAssertTrue(summary.contains("最近 2 次自检通过 1 次"))
        XCTAssertTrue(summary.contains("不要用于恢复"))
        XCTAssertEqual(BackupSelfCheckView.historySummaryText(history: []), "")
        let exported = BackupSelfCheckView.historyExportText(history: history)
        XCTAssertTrue(exported.contains("通过 · 12 个文件"))
        XCTAssertTrue(exported.contains("未通过"))
        XCTAssertFalse(exported.contains(".zip"))
    }

    // MARK: Workbench visible recent entries

    func testVisibleRecentEntries() {
        let recent = ["bazi", "classics", "unknown", "ziwei"]
        XCTAssertEqual(
            ProfessionalWorkbenchView.visibleRecentEntries(
                recent, hasPerson: true),
            ["bazi", "classics", "ziwei"])
        XCTAssertEqual(
            ProfessionalWorkbenchView.visibleRecentEntries(
                recent, hasPerson: false),
            ["classics"])
        XCTAssertEqual(
            ProfessionalWorkbenchView.visibleRecentEntries(
                [], hasPerson: false), [])
    }
}
