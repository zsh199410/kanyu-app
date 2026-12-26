import XCTest
@testable import Kanyu

/// Build 663 UI-into-main-interface coverage: press-scale pure helper,
/// KyV6 token aliasing onto the 662 KanyuV6 scale, badge padding token,
/// elevated third-surface hex values. Presentation tokens only; no
/// engine rules, no chart semantics. Expectations hand-computed.
final class ProfessionalBuild663Tests: XCTestCase {

    // MARK: Press feedback (KyPressButtonStyle / KyV2.pressScale)

    func testPressScale() {
        // Normal: 662 press token 0.97 exactly.
        XCTAssertEqual(KyV2.pressScale(reduceMotion: false), 0.97,
                       accuracy: 0.0001)
        // Reduce Motion: no shrink at all.
        XCTAssertEqual(KyV2.pressScale(reduceMotion: true), 1,
                       accuracy: 0.0001)
        // Same value the 662 primary/secondary/ghost buttons use.
        XCTAssertEqual(KyV2.pressScale(reduceMotion: false),
                       KanyuV6.Metric.pressScale, accuracy: 0.0001)
    }

    // MARK: KyV6 home tokens alias the 662 scale (one ruler)

    func testKyV6TokensAliasKanyuV6() {
        // Page inset 20, inner radius 14 (676 radius ladder, was 12),
        // section gap 16 (8pt grid, was 15), minimum target 44.
        XCTAssertEqual(KyV6.pageHorizontalMargin, 20)
        XCTAssertEqual(KyV6.cardCornerSmall, 14)
        XCTAssertEqual(KyV6.sectionSpacing, 16)
        XCTAssertEqual(KyV6.minTapTarget, 44)
        XCTAssertEqual(KyV6.pageHorizontalMargin, KanyuV6.Metric.pageInset)
        XCTAssertEqual(KyV6.cardCornerSmall, KanyuV6.Metric.innerRadius)
        XCTAssertEqual(KyV6.sectionSpacing, KanyuV6.Metric.spaceM)
        XCTAssertEqual(KyV6.minTapTarget, KanyuV6.Metric.minimumHitTarget)
    }

    // MARK: Badge + elevated surface

    func testBadgePaddingAndElevatedHex() {
        // KyBadge horizontal padding matches KanyuV6Badge (10pt).
        XCTAssertEqual(KyV2.badgeHorizontalPadding, 10)
        // Elevated third surface: light #EFE9DA / dark #242830,
        // distinct from paper #F6F1E6 / obsidian #111317 and from
        // card ivory #FCFBF7 / jadeCard #1A1D23 (three-level depth).
        XCTAssertEqual(KanyuV6.Hex.elevatedLight, 0xEFE9DA)
        XCTAssertEqual(KanyuV6.Hex.elevatedDark, 0x242830)
        XCTAssertNotEqual(KanyuV6.Hex.elevatedLight, KanyuV6.Hex.paper)
        XCTAssertNotEqual(KanyuV6.Hex.elevatedLight, KanyuV6.Hex.ivory)
        XCTAssertNotEqual(KanyuV6.Hex.elevatedDark, KanyuV6.Hex.obsidian)
        XCTAssertNotEqual(KanyuV6.Hex.elevatedDark, KanyuV6.Hex.jadeCard)
    }

    // MARK: Home rhythm values used by HomeTabs / AllToolsView

    func testHomeRhythmTokens() {
        // Section stack gap 16, row gap 12, card radius 18,
        // shadow radius 10 / y 3 (662 kyCard soft shadow).
        XCTAssertEqual(KanyuV6.Metric.spaceM, 16)
        XCTAssertEqual(KanyuV6.Metric.rowGap, 12)
        XCTAssertEqual(KanyuV6.Metric.cardRadius, 20) // 676 圆角阶梯
        XCTAssertEqual(KanyuV6.Metric.cardShadowRadius, 14) // 676 双层柔影
        XCTAssertEqual(KanyuV6.Metric.cardShadowY, 4) // 676 双层柔影
        // Stagger cap still 240ms for tool-row entrance:
        // index 2 -> 0.08, index 9 -> capped 0.24.
        XCTAssertEqual(KanyuV6.Motion.staggerDelay(index: 2,
                                                   reduceMotion: false),
                       0.08, accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Motion.staggerDelay(index: 9,
                                                   reduceMotion: false),
                       0.24, accuracy: 0.0001)
    }
}
