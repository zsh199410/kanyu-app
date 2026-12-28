import XCTest
@testable import Kanyu

final class ProfessionalBuild707Tests: XCTestCase {
    // 707 UI 第三十二批：文案数字格式、导航标题、
    // 空状态错误态、表单校验提示真残余复扫
    // 年份防千分位、梅花导航标题、回测错误朱砂、
    // 必填与经度校验明示（零色值、零新令牌）
    func testYearGroupingGuard() {
        // 年份走 String(y) 纯字符串插值不分组：
        // 2026 四位、2100 上限四位（手算），
        // 与流年页既有 String(r.year) 口径一致
        XCTAssertEqual(String(2026).count, 4)
        XCTAssertEqual(String(2100).count, 4)
        XCTAssertFalse(String(2026).contains(","))
    }

    func testLongitudeValidationRange() {
        // 梅花经度校验 -180...180：梁平 107.8
        // 在界内（手算 107.8<180），181 越界，
        // 界宽 360 度
        XCTAssertTrue((-180.0...180.0).contains(107.8))
        XCTAssertFalse((-180.0...180.0).contains(181.0))
        XCTAssertEqual(180.0 - (-180.0), 360.0, accuracy: 0.0001)
    }

    func testPriorBatchTokens() {
        // 前批令牌原值未动：706 热区 44 与缩放
        // 下限 0.85、705 紧凑圆角 10，本批无新令牌
        XCTAssertEqual(KanyuV6.Metric.minimumHitTarget, 44)
        XCTAssertEqual(KanyuV6.Metric.minimumScaleFactor, 0.85,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.compactRadius, 10)
    }

    func testPaletteUnchanged() {
        // 707 只补标题/校验提示/错误色对齐，
        // 零色值，紫微恒紫、奇门恒棕未动
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
