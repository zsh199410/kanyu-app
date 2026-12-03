import XCTest
@testable import Kanyu

/// D9 PDF projection regression: no algorithm or golden fixture changes.
final class V3PDFRemedyD9Tests: XCTestCase {
    private let sentinel = "旧引擎化解时间表：回血期"

    private func fixture() -> (Person, BaziChart, V3PosterConsistentCopy) {
        let person = Person(name: "D9回归", birthEpoch: 946684800)
        let chart = BaziEngine.cachedPaipan(clock: person.birthDate, gender: person.gender,
            longitude: person.useLongitude ? person.longitude : nil)
        return (person, chart, V3PosterConsistentCopy(chart: chart))
    }

    func testProfessionalAndCompletePDFSharePosterD8RemedyAndTimeWindow() {
        let (person, _, copy) = fixture()
        for tier in [ReportTier.professional, .complete] {
            let lines = ReportBuilder.lines(for: person, tier: tier)
            let head = try! XCTUnwrap(lines.firstIndex(where: { $0.contains("如何化解（破局调理）") }))
            XCTAssertTrue(lines[head].contains(copy.remedy), "\(tier)")
            XCTAssertTrue(lines.contains("时间范围：" + copy.timeWindowSummary))
            XCTAssertTrue(lines.contains("现实建议：" + copy.realityAdvice))
            XCTAssertFalse(lines.joined(separator: "\n").contains("回血期"))
            XCTAssertTrue(lines.joined(separator: "\n").contains("调候优先"))
            if tier == .complete {
                XCTAssertTrue(lines.contains(copy.remedy))
                XCTAssertTrue(lines.contains("  时间范围：" + copy.timeWindowSummary))
                XCTAssertTrue(lines.contains("  现实建议：" + copy.realityAdvice))
                XCTAssertTrue(lines.contains("  展示依据：预测单喜忌（调候优先）；运干与运支本气按原排盘和大运序列逐运核对。"))
            }
        }
    }

    func testG2AdviceDoesNotReintroduceLegacyRemedy() {
        let (_, _, copy) = fixture()
        let legacy = InterpretItem(title: "事业方向", conclusion: "原结论",
            links: [("盘面", "原依据")], advice: sentinel)
        let rendered = ReportD9Copy.project(legacy, copy: copy)
        XCTAssertEqual(rendered.advice, copy.realityAdvice)
        XCTAssertEqual(rendered.conclusion, "原结论")
        XCTAssertEqual(rendered.links.first?.text, "原依据")
    }

    func testD8MixedAndAvoidOnlyDecadeLabelsAreSharedWithPDF() {
        let mixed = V3PosterConsistentCopy.decade(ganZhi: "乙亥", startYear: 2008,
            xi: [0, 1], ji: [3, 4])
        let avoid = V3PosterConsistentCopy.decade(ganZhi: "癸酉", startYear: 2028,
            xi: [0, 1], ji: [3, 4])
        XCTAssertTrue(mixed.hasFavor && mixed.hasAvoid)
        XCTAssertFalse(avoid.hasFavor)
        let (_, _, copy) = fixture()
        for row in copy.decadeRows {
            XCTAssertEqual(copy.timeWindowSummary.contains(row.label), row.hasFavor)
            if row.hasFavor && row.hasAvoid {
                XCTAssertTrue(copy.timeWindowSummary.contains(row.label + "（喜忌并见）"))
            }
        }
    }

    func testConcisePDFRemainsIndependentOfD9Projection() {
        let (person, chart, _) = fixture()
        let concise = ReportBuilder.lines(for: person, tier: .concise)
        let raw = InterpretEngine.interpret(chart: chart)
            .filter { InterpretEngine.coreTitles.contains($0.title) }
        for item in raw {
            let first = item.conclusion.split(separator: "。", maxSplits: 1,
                omittingEmptySubsequences: true).first.map { String($0) + "。" } ?? item.conclusion
            XCTAssertTrue(concise.contains(where: { $0.contains(item.title + "：" + first) }))
        }
    }
}
