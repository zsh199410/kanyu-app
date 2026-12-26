import XCTest
@testable import Kanyu

/// Build 662 new-logic coverage: classics per-book counts, narrative
/// aux-star palace combination reconciliation, archive date span,
/// perf overall stats, Qwen history export, contrast summary,
/// backup consecutive passes, workbench hidden recent count.
/// Synthetic facts only; no engine rules re-derived.
/// Every expectation below was hand-computed from the inputs.
final class ProfessionalBuild662Tests: XCTestCase {

    // MARK: Classics per-book counts

    private func entry(id: String, book: String) -> ClassicEvidenceEntry {
        ClassicEvidenceEntry(id: id, book: book, chapter: "論用神",
                             source: "底本", lineNumber: 3, original: "用神專求月令",
                             paraphrase: "白话", note: "", sourceURL: "")
    }

    func testBookCountsOrderAndCounts() {
        // 输入序 真诠/滴天髓/真诠：保首次出现序，真诠 2 条、滴天髓 1 条。
        let counts = ClassicRetrievalIndex.bookCounts(in: [
            entry(id: "a", book: "子平真诠"),
            entry(id: "b", book: "滴天髓"),
            entry(id: "c", book: "子平真诠"),
        ])
        XCTAssertEqual(counts.map { "\($0.0):\($0.1)" },
                       ["子平真诠:2", "滴天髓:1"])
        XCTAssertTrue(ClassicRetrievalIndex.bookCounts(in: []).isEmpty)
    }

    // MARK: Narrative aux-star palace combination

    private func draft(_ text: String) -> String {
        "{\"text\":\"\(text)\",\"evidenceIDs\":[\"f1\"]}"
    }
    private func facts(_ value: String) -> [LocalAIFact] {
        [LocalAIFact(id: "f1", title: "事实", value: value)]
    }

    func testAuxStarPalaceMismatchRejected() {
        // 命宫在事实源坐的是文曲，把文昌安到命宫须拦截。
        let wrong = ProfessionalNarrativeContract.validateDetailed(
            draft("文昌在命宫。"),
            facts: facts("文曲在命宫"))
        guard case .rejected(let issues) = wrong else {
            return XCTFail("应拦截")
        }
        XCTAssertTrue(issues.contains { $0.category == "宫位星曜" })
    }

    func testAuxStarPalaceMatchAndNegationPass() {
        let ok = ProfessionalNarrativeContract.validateDetailed(
            draft("文昌在命宫。"),
            facts: facts("文昌在命宫"))
        guard case .valid = ok else { return XCTFail("组合在事实源应放行") }
        // 否定句放行：未见文昌在命宫，不因事实源无此组合拦截。
        let negated = ProfessionalNarrativeContract.validateDetailed(
            draft("未见文昌在命宫。"),
            facts: facts("文曲在命宫"))
        guard case .valid = negated else { return XCTFail("否定句应放行") }
    }

    // MARK: Archive date span

    func testArchiveDateSpanDays() {
        let start = Date(timeIntervalSince1970: 1_767_225_600) // 2026-01-01 UTC
        let plusThreeDays = start.addingTimeInterval(3 * 86_400)
        XCTAssertEqual(
            EvidenceReportArchiveView.dateSpanDays(
                dates: [plusThreeDays, start]),
            3)
        XCTAssertEqual(
            EvidenceReportArchiveView.dateSpanDays(dates: [start]), 0)
        XCTAssertNil(EvidenceReportArchiveView.dateSpanDays(dates: []))
    }

    // MARK: Perf overall stats

    func testPerfOverallStats() {
        func record(_ point: KyPerf.Point, _ ms: Double) -> KyPerf.Record {
            KyPerf.Record(id: UUID(), point: point, milliseconds: ms,
                          count: nil, date: Date())
        }
        // 100（检索阈值300，不慢）/ 400（检索，偏慢）/ 2000（启动阈值1000，偏慢）
        // 平均 2500/3≈833.333，中位 400，最慢 2000，偏慢 2 次。
        let stats = KyPerf.overallStats(records: [
            record(.classicsSearch, 100),
            record(.classicsSearch, 400),
            record(.launch, 2000),
        ])
        XCTAssertEqual(stats?.count, 3)
        XCTAssertEqual(stats?.averageMs ?? 0, 2500.0 / 3.0, accuracy: 0.001)
        XCTAssertEqual(stats?.medianMs, 400)
        XCTAssertEqual(stats?.slowestMs, 2000)
        XCTAssertEqual(stats?.slowCount, 2)
        XCTAssertNil(KyPerf.overallStats(records: []))
    }

    // MARK: Qwen history export

    func testQwenHistoryExportText() {
        let text = QwenModelState.historyExportText([
            QwenModelState.InferenceRecord(
                date: Date(timeIntervalSince1970: 1_767_225_600),
                seconds: 2.5, outputChars: 100),
        ])
        XCTAssertTrue(text.contains("只含时刻、耗时与输出字数"))
        XCTAssertTrue(text.contains("2.5 秒"))
        XCTAssertTrue(text.contains("输出 100 字"))
        let empty = QwenModelState.historyExportText([])
        XCTAssertTrue(empty.contains("本地推理记录"))
        XCTAssertFalse(empty.contains("输出 100"))
    }

    // MARK: Contrast summary

    func testContrastSummaryText() {
        // 4.5 通过、3.0 仅大字、2.9 偏低、nil 无法解析、7.0 通过。
        XCTAssertEqual(
            KyPerfPanelView.contrastSummaryText(rows: [
                ("a", 4.5), ("b", 3.0), ("c", 2.9), ("d", nil), ("e", 7.0),
            ]),
            "汇总：通过 2 组 · 仅大字 1 组 · 偏低 1 组 · 无法解析 1 组")
        XCTAssertEqual(
            KyPerfPanelView.contrastSummaryText(rows: [("a", 5.0)]),
            "汇总：通过 1 组")
    }

    // MARK: Backup consecutive passes

    func testBackupConsecutivePasses() {
        func record(_ passed: Bool) -> BackupSelfCheckView.CheckRecord {
            BackupSelfCheckView.CheckRecord(
                date: Date(), passed: passed, fileCount: 3)
        }
        // 新到旧：通过、通过、未通过、通过 → 连续 2 次即停。
        XCTAssertEqual(
            BackupSelfCheckView.consecutivePasses(
                history: [record(true), record(true),
                          record(false), record(true)]),
            2)
        XCTAssertEqual(
            BackupSelfCheckView.consecutivePasses(
                history: [record(false), record(true)]),
            0)
        XCTAssertEqual(
            BackupSelfCheckView.consecutivePasses(history: []), 0)
        XCTAssertEqual(
            BackupSelfCheckView.consecutivePasses(
                history: [record(true)]),
            1)
    }

    // MARK: Workbench hidden recent count

    func testWorkbenchHiddenRecentCount() {
        let recent = ["bazi", "qimen", "unknown", "ziwei"]
        // 无命主：只剩 qimen 可见，滤掉 bazi/unknown/ziwei 共 3 个。
        XCTAssertEqual(
            ProfessionalWorkbenchView.hiddenRecentCount(
                recent, hasPerson: false),
            3)
        // 有命主：只滤 unknown，共 1 个。
        XCTAssertEqual(
            ProfessionalWorkbenchView.hiddenRecentCount(
                recent, hasPerson: true),
            1)
        XCTAssertEqual(
            ProfessionalWorkbenchView.hiddenRecentCount(
                [], hasPerson: false),
            0)
    }

    // MARK: 662 UI tokens & motion (hand-calculated)

    func testUISpacingGridAndTargets() {
        // 8pt grid with 4pt half-step: 4/8/12/16/24/32.
        XCTAssertEqual(KanyuV6.Metric.spacingScale, [4, 8, 12, 16, 24, 32])
        XCTAssertEqual(KanyuV6.Metric.minimumHitTarget, 44)
        XCTAssertEqual(KanyuV6.Metric.pressScale, 0.97, accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.cardRadius, 20) // 676 圆角阶梯
        XCTAssertEqual(KanyuV6.Metric.pageInset, 20)
    }

    func testUIStaggerDelay() {
        // 40ms per step: index 1 -> 0.04, 3 -> 0.12, capped 0.24 at 6+.
        XCTAssertEqual(KanyuV6.Motion.staggerDelay(index: 0, reduceMotion: false), 0)
        XCTAssertEqual(KanyuV6.Motion.staggerDelay(index: 1, reduceMotion: false), 0.04, accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Motion.staggerDelay(index: 3, reduceMotion: false), 0.12, accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Motion.staggerDelay(index: 6, reduceMotion: false), 0.24, accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Motion.staggerDelay(index: 20, reduceMotion: false), 0.24, accuracy: 0.0001)
        // Reduce Motion: no stagger at any index.
        XCTAssertEqual(KanyuV6.Motion.staggerDelay(index: 5, reduceMotion: true), 0)
    }
}
