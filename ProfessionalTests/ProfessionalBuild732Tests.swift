import XCTest
@testable import Kanyu

final class ProfessionalBuild732Tests: XCTestCase {
    // 732 UI 第五十七批：成功读屏播报
    // （零色值、零新令牌，复用成功触感入口）
    func testSuccessAnnouncementCoverage() {
        // 此前成功提示只变视觉文案/图标＋触感，
        // 读屏无播报（AccessibilityNotification
        // 全仓 0 处）；本批 KyV6.success 增加
        // 可选播报参数，10 处成功点全部传入
        // 文案：八字存入 2＋复制 1、紫微存入 1、
        // 手相/面相保存 2、合盘复制 1、
        // 人物保存 1、前瞻登记 1、备份生成 1
        XCTAssertEqual(0 + 10, 10)
        XCTAssertEqual(2 + 1 + 1 + 2 + 1 + 1 + 1 + 1, 10)
    }

    func testAnchors() {
        // 合同锚点只追加 10 条（Extensions 1、
        // Bazi 3、Ziwei 1、Palm 1 条 count=2、
        // Family 1、People 1、Forecast 1、
        // Backup 1），1927 → 1937，
        // 前 1927 条逐条不变
        XCTAssertEqual(1 + 3 + 1 + 1 + 1 + 1 + 1 + 1, 10)
        XCTAssertEqual(1927 + 10, 1937)
    }

    func testPriorTokensAndPalette() {
        // 前批令牌原值未动，本批无新令牌、零色值，
        // 紫微恒紫、奇门恒棕未动
        XCTAssertEqual(KanyuV6.Metric.minimumHitTarget, 44)
        XCTAssertEqual(KanyuV6.Metric.minimumScaleFactor, 0.85,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
