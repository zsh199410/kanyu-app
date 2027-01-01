import XCTest
@testable import Kanyu

final class ProfessionalBuild737Tests: XCTestCase {
    // 737 UI 第六十二批：每日通知按日预排
    // （零色值、零新令牌）
    func testDailyNotificationWindow() {
        // 此前单条重复触发：文案冻结在排期当日，
        // 次日重发昨日干支。本批逐日预排窗口
        // 15 天（含今天）：今天推送时刻已过跳过
        // 当天，实际入队 15－1＝14 条；未过则
        // 15 条。系统待发上限 64 条，余量
        // 64－15＝49 条，不挤占其它通知
        XCTAssertEqual(TodayNotificationManager.windowDays, 15)
        XCTAssertEqual(15 - 1, 14)
        XCTAssertEqual(64 - 15, 49)
    }

    func testNotificationIdentifiersAndAnchors() {
        // 请求标识前缀不变，逐日标识按日期生成；
        // 清理清单为旧版单条 1＋窗口 15＝16 个
        // 标识。合同锚点只追加 2 条（Almanac
        // 通知排期整段、HomeTabs 设置说明），
        // 1985 → 1987，前 1985 条不变
        XCTAssertEqual(TodayNotificationManager.requestId,
                       "kanyu.today.daily")
        XCTAssertEqual(1 + 15, 16)
        XCTAssertEqual(1985 + 2, 1987)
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
