import XCTest
@testable import Kanyu

/// Build 662 boundary coverage: floor-measure math, report-image paging,
/// and ThreeScope audit/topic completeness states. Synthetic facts only;
/// no engine rules are re-derived here.
final class ProfessionalBoundaryTests: XCTestCase {
    private typealias Point = ProfessionalFloorMeasureMath.Point

    // MARK: - ProfessionalFloorMeasureMath

    func testFloorPixelsValidAndBoundaries() throws {
        let diagonal = try XCTUnwrap(ProfessionalFloorMeasureMath.pixels(
            Point(x: 0, y: 0), Point(x: 0.3, y: 0.4), width: 1000, height: 1000))
        XCTAssertEqual(diagonal, 500, accuracy: 0.0001)
        // Image-size upper bound is inclusive.
        XCTAssertNotNil(ProfessionalFloorMeasureMath.pixels(
            Point(x: 0, y: 0), Point(x: 0.001, y: 0), width: 100_000, height: 1000))
        // Sub-2px segments are not measurable.
        XCTAssertNil(ProfessionalFloorMeasureMath.pixels(
            Point(x: 0, y: 0), Point(x: 0.001, y: 0), width: 1000, height: 1000))
        XCTAssertNil(ProfessionalFloorMeasureMath.pixels(
            Point(x: 0.5, y: 0.5), Point(x: 0.5, y: 0.5), width: 1000, height: 1000))
    }

    func testFloorPixelsRejectsInvalidInputs() {
        let origin = Point(x: 0, y: 0)
        let far = Point(x: 0.5, y: 0.5)
        XCTAssertNil(ProfessionalFloorMeasureMath.pixels(Point(x: 1.01, y: 0), far, width: 1000, height: 1000))
        XCTAssertNil(ProfessionalFloorMeasureMath.pixels(Point(x: 0, y: -0.01), far, width: 1000, height: 1000))
        XCTAssertNil(ProfessionalFloorMeasureMath.pixels(Point(x: .nan, y: 0), far, width: 1000, height: 1000))
        XCTAssertNil(ProfessionalFloorMeasureMath.pixels(origin, far, width: 0, height: 1000))
        XCTAssertNil(ProfessionalFloorMeasureMath.pixels(origin, far, width: 1000, height: -1))
        XCTAssertNil(ProfessionalFloorMeasureMath.pixels(origin, far, width: 100_001, height: 1000))
        XCTAssertNil(ProfessionalFloorMeasureMath.pixels(origin, far, width: .infinity, height: 1000))
    }

    func testFloorMetersRatioAreaAndAspect() throws {
        // Reference segment 500px is known to be 4m, so scale is 0.008 m/px.
        let reference = [Point(x: 0, y: 0), Point(x: 0.5, y: 0)]
        let shortSide = try XCTUnwrap(ProfessionalFloorMeasureMath.meters(
            reference: reference, target: [Point(x: 0, y: 0), Point(x: 0.375, y: 0)],
            width: 1000, height: 1000, known: 4))
        let longSide = try XCTUnwrap(ProfessionalFloorMeasureMath.meters(
            reference: reference, target: [Point(x: 0, y: 0), Point(x: 0, y: 0.5)],
            width: 1000, height: 1000, known: 4))
        XCTAssertEqual(shortSide, 3, accuracy: 0.0001)
        XCTAssertEqual(longSide, 4, accuracy: 0.0001)
        // No area/aspect API exists in production; lock the composed math
        // callers rely on (rectangle area and long/short ratio).
        XCTAssertEqual(shortSide * longSide, 12, accuracy: 0.0001)
        XCTAssertEqual(longSide / shortSide, 4.0 / 3.0, accuracy: 0.0001)
    }

    func testFloorMetersRejectsInvalidInputs() {
        let reference = [Point(x: 0, y: 0), Point(x: 0.5, y: 0)]
        let target = [Point(x: 0, y: 0), Point(x: 0.25, y: 0)]
        XCTAssertNil(ProfessionalFloorMeasureMath.meters(
            reference: [Point(x: 0, y: 0)], target: target, width: 1000, height: 1000, known: 4))
        XCTAssertNil(ProfessionalFloorMeasureMath.meters(
            reference: reference, target: target + target, width: 1000, height: 1000, known: 4))
        XCTAssertNil(ProfessionalFloorMeasureMath.meters(
            reference: reference, target: target, width: 1000, height: 1000, known: 0.001))
        XCTAssertNil(ProfessionalFloorMeasureMath.meters(
            reference: reference, target: target, width: 1000, height: 1000, known: 1001))
        XCTAssertNil(ProfessionalFloorMeasureMath.meters(
            reference: reference, target: target, width: 1000, height: 1000, known: .nan))
        // Reference shorter than 10px cannot anchor a scale.
        XCTAssertNil(ProfessionalFloorMeasureMath.meters(
            reference: [Point(x: 0, y: 0), Point(x: 0.005, y: 0)], target: target,
            width: 1000, height: 1000, known: 4))
        // Known-length bounds are inclusive.
        XCTAssertNotNil(ProfessionalFloorMeasureMath.meters(
            reference: reference, target: target, width: 1000, height: 1000, known: 0.01))
        XCTAssertNotNil(ProfessionalFloorMeasureMath.meters(
            reference: reference, target: target, width: 1000, height: 1000, known: 1000))
    }

    // MARK: - ProfessionalReportImagePlan

    func testReportImagePlanGroupingBoundaries() throws {
        XCTAssertEqual(try ProfessionalReportImagePlan.groups(heights: [8192]),
                       [.init(range: 0..<1, height: 8192)])
        XCTAssertEqual(try ProfessionalReportImagePlan.groups(heights: [4096, 4096]),
                       [.init(range: 0..<2, height: 8192)])
        XCTAssertEqual(try ProfessionalReportImagePlan.groups(heights: [4096, 4097]),
                       [.init(range: 0..<1, height: 4096), .init(range: 1..<2, height: 4097)])
        XCTAssertEqual(try ProfessionalReportImagePlan.groups(heights: [1684, 1684, 1684, 1684, 1684]),
                       [.init(range: 0..<4, height: 6736), .init(range: 4..<5, height: 1684)])
        XCTAssertEqual(try ProfessionalReportImagePlan.groups(heights: Array(repeating: 1, count: 128)).count, 1)
    }

    func testReportImagePlanNeverDropsPages() throws {
        let heights = [3000, 3000, 3000, 100, 8192, 1]
        let groups = try ProfessionalReportImagePlan.groups(heights: heights)
        XCTAssertEqual(groups.first?.range.lowerBound, 0)
        XCTAssertEqual(groups.last?.range.upperBound, heights.count)
        for (previous, next) in zip(groups, groups.dropFirst()) {
            XCTAssertEqual(previous.range.upperBound, next.range.lowerBound)
        }
        XCTAssertEqual(groups.reduce(0) { $0 + $1.height }, heights.reduce(0, +))
        XCTAssertTrue(groups.allSatisfy { $0.height <= ProfessionalReportImagePlan.maxHeight })
    }

    func testReportImagePlanRejectsInvalidPages() {
        for heights in [[Int](), [0], [-1], [8193], [100, 0]] {
            XCTAssertThrowsError(try ProfessionalReportImagePlan.groups(heights: heights)) { error in
                guard case ProfessionalReportImagePlan.Failure.invalidPage = error else {
                    return XCTFail("expected invalidPage for \(heights), got \(error)")
                }
            }
        }
        XCTAssertThrowsError(try ProfessionalReportImagePlan.groups(
            heights: Array(repeating: 1, count: 129))) { error in
            guard case ProfessionalReportImagePlan.Failure.tooManyPages = error else {
                return XCTFail("expected tooManyPages, got \(error)")
            }
        }
    }

    // MARK: - ThreeScopeAudit completeness states

    private func fact(_ id: String, _ title: String = "字段", _ value: String = "值")
        -> ThreeTopicAnalysis.Fact {
        .init(id: id, title: title, value: value)
    }

    private func sections(bazi: [ThreeTopicAnalysis.Fact] = [],
                          ziwei: [ThreeTopicAnalysis.Fact] = [],
                          cross: [ThreeTopicAnalysis.Fact] = [],
                          qimen: [ThreeTopicAnalysis.Fact] = [],
                          receipts: [String: String] = ["bazi": "口径", "ziwei": "口径",
                                                         "cross": "口径", "qimen": "口径"])
        -> [ThreeTopicAnalysis.Section] {
        [.init(id: "bazi", title: "八字", receipt: receipts["bazi"] ?? "未提供口径", facts: bazi),
         .init(id: "ziwei", title: "紫微", receipt: receipts["ziwei"] ?? "未提供口径", facts: ziwei),
         .init(id: "cross", title: "双术", receipt: receipts["cross"] ?? "未提供口径", facts: cross),
         .init(id: "qimen", title: "奇门", receipt: receipts["qimen"] ?? "未提供口径", facts: qimen)]
    }

    func testAuditAllMissingIsUnavailableAndExplicit() {
        let rows = ThreeScopeAudit.inspect(topic: .career, palace: 3, sections: sections())
        XCTAssertEqual(rows.map(\.id), ["bazi", "ziwei", "cross", "qimen", "scope"])
        XCTAssertEqual(rows.map(\.state), [.unavailable, .unavailable, .unavailable, .unavailable, .separate])
        XCTAssertTrue(rows[0].detail.contains("0/4"))
        XCTAssertTrue(rows[0].detail.contains("缺少：day_master"))
        XCTAssertTrue(rows[2].detail.contains("不补造"))
        XCTAssertTrue(rows[3].detail.contains("palace_3"))
        XCTAssertTrue(rows[4].detail.contains("人工指定"))
        XCTAssertTrue(rows.allSatisfy { $0.evidenceIDs.isEmpty })
    }

    func testAuditPartialStatesNameWhatIsMissing() {
        let rows = ThreeScopeAudit.inspect(topic: .career, palace: 3, sections: sections(
            bazi: [fact("day_master")],
            ziwei: [fact("ming"), fact("palace_0", "官禄宫")],
            cross: [fact("cross_bazi_x", "事业·八字信号")],
            qimen: [fact("pillars")]))
        XCTAssertEqual(rows.map(\.state), [.partial, .partial, .partial, .partial, .separate])
        XCTAssertEqual(rows[0].evidenceIDs, ["bazi_day_master"])
        XCTAssertTrue(rows[0].detail.contains("1/4"))
        XCTAssertTrue(rows[0].detail.contains("ten_gods"))
        XCTAssertTrue(rows[1].detail.contains("缺少宫位：命宫、迁移宫"))
        XCTAssertTrue(rows[1].detail.contains("缺少基础字段：shen、ju"))
        XCTAssertTrue(rows[3].detail.contains("palace_3"))
    }

    func testAuditCompleteIsPresentAndMissingReceiptIsPartial() {
        let bazi = ["day_master", "ten_gods", "hidden_ten_gods", "pillars"].map { fact($0) }
        let ziwei = [fact("ming"), fact("shen"), fact("ju"),
                     fact("palace_0", "官禄宫"), fact("palace_1", "命宫"), fact("palace_2", "迁移宫")]
        let cross = [fact("cross_bazi_x", "事业·八字信号"), fact("cross_ziwei_x", "事业·紫微信号")]
        let qimen = ["pillars", "ju", "jieqi", "zhifu", "zhishi", "palace_3"].map { fact($0) }

        let complete = ThreeScopeAudit.inspect(topic: .career, palace: 3, sections: sections(
            bazi: bazi, ziwei: ziwei, cross: cross, qimen: qimen))
        XCTAssertEqual(complete.map(\.state), [.present, .present, .present, .present, .separate])

        // Same facts, but no calculation receipt: never "present".
        let noReceipt = ThreeScopeAudit.inspect(topic: .career, palace: 3, sections: sections(
            bazi: bazi, ziwei: ziwei, cross: cross, qimen: qimen,
            receipts: ["bazi": "未提供口径", "ziwei": "", "cross": "尚无双术资料", "qimen": "口径"]))
        XCTAssertEqual(noReceipt.map(\.state), [.partial, .partial, .partial, .present, .separate])
        XCTAssertTrue(noReceipt[0].detail.contains("缺少计算口径"))
        XCTAssertTrue(noReceipt[1].detail.contains("缺少计算口径"))
    }

    func testAuditMismatchedCrossPairIsPartial() {
        let rows = ThreeScopeAudit.inspect(topic: .wealth, palace: nil, sections: sections(
            cross: [fact("cross_bazi_a", "财运·八字信号"), fact("cross_ziwei_b", "财运·紫微信号")]))
        XCTAssertEqual(rows[2].state, .partial)
        // No palace chosen: qimen needs only the five base fields, scope says so.
        XCTAssertTrue(rows[3].detail.contains("0/5"))
        XCTAssertTrue(rows[4].detail.contains("尚未人工指定"))
    }

    func testAuditTopicWithoutCrossSignalIsNotApplicable() {
        let rows = ThreeScopeAudit.inspect(topic: .overview, palace: 1, sections: sections(
            cross: [fact("cross_bazi_x", "事业·八字信号")]))
        XCTAssertEqual(rows[2].state, .notApplicable)
        XCTAssertTrue(rows[2].evidenceIDs.isEmpty)
    }

    func testAuditWhitespaceOnlyValueCountsAsMissing() {
        let rows = ThreeScopeAudit.inspect(topic: .career, palace: 3, sections: sections(
            bazi: [fact("day_master", "日主", "  \n")]))
        XCTAssertEqual(rows[0].state, .unavailable)
        XCTAssertTrue(rows[0].detail.contains("0/4"))
    }

    func testAuditInvalidShapesCollapseToSingleInvalidRow() {
        let valid = sections()
        let cases: [[ThreeTopicAnalysis.Section]] = [
            Array(valid.dropLast()),                       // missing qimen section
            [valid[0], valid[0], valid[2], valid[3]],      // duplicated bazi, no ziwei
            sections(bazi: [fact("pillars"), fact("pillars")]), // duplicated fact id
        ]
        for input in cases {
            let rows = ThreeScopeAudit.inspect(topic: .career, palace: 3, sections: input)
            XCTAssertEqual(rows.map(\.id), ["invalid"])
            XCTAssertEqual(rows[0].state, .invalid)
            XCTAssertTrue(rows[0].detail.contains("不输出综合结论"))
        }
        for palace in [0, 10] {
            let rows = ThreeScopeAudit.inspect(topic: .career, palace: palace, sections: valid)
            XCTAssertEqual(rows.map(\.state), [.invalid], "palace \(palace)")
        }
    }

    // MARK: - ThreeTopicAnalysis organize / balanced

    func testOrganizeRejectsDuplicatesAndBadPalace() {
        XCTAssertNil(ThreeTopicAnalysis.organize(
            topic: .career, bazi: [fact("pillars"), fact("pillars")],
            ziwei: [], qimen: [], cross: [], palace: 3, receipts: [:]))
        XCTAssertNil(ThreeTopicAnalysis.organize(
            topic: .career, bazi: [], ziwei: [], qimen: [], cross: [], palace: 10, receipts: [:]))
        XCTAssertNotNil(ThreeTopicAnalysis.organize(
            topic: .career, bazi: [], ziwei: [], qimen: [], cross: [], palace: nil, receipts: [:]))
    }

    func testOrganizeDropsEmptyValuesAndDefaultsReceipt() throws {
        let organized = try XCTUnwrap(ThreeTopicAnalysis.organize(
            topic: .overview,
            bazi: [fact("pillars", "四柱", ""), fact("day_master")],
            ziwei: [fact("ming"), fact("palace_0", "命宫"), fact("palace_1", "身宫")],
            qimen: [fact("pillars"), fact("palace_3")],
            cross: [fact("cross_bazi_x", "事业·八字信号")],
            palace: 3, receipts: ["bazi": "八字口径"]))
        XCTAssertEqual(organized.map(\.id), ["bazi", "ziwei", "cross", "qimen"])
        XCTAssertEqual(organized[0].facts.map(\.id), ["day_master"])
        XCTAssertEqual(organized[0].receipt, "八字口径")
        XCTAssertEqual(organized[1].receipt, "未提供口径")
        // Overview has no cross topic: dual-signal section stays empty.
        XCTAssertTrue(organized[2].facts.isEmpty)
        XCTAssertEqual(organized[3].facts.map(\.id), ["pillars", "palace_3"])
    }

    func testBalancedRoundRobinLimitAndGuards() {
        let input = sections(
            bazi: [fact("b1"), fact("b2"), fact("b3")],
            ziwei: [fact("z1"), fact("z2"), fact("z3")])
        let limited = ThreeTopicAnalysis.balanced(input, limit: 4)
        XCTAssertEqual(limited.map(\.id), ["bazi_b1", "ziwei_z1", "bazi_b2", "ziwei_z2"])
        XCTAssertEqual(ThreeTopicAnalysis.balanced(input, limit: 100).count, 6)
        XCTAssertTrue(ThreeTopicAnalysis.balanced(input, limit: 0).isEmpty)
        XCTAssertTrue(ThreeTopicAnalysis.balanced([], limit: 4).isEmpty)
        XCTAssertTrue(ThreeTopicAnalysis.balanced([input[0], input[0]], limit: 4).isEmpty)
    }
}
