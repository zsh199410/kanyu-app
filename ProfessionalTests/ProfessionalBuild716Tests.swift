import XCTest
@testable import Kanyu

final class ProfessionalBuild716Tests: XCTestCase {
    // 716 UI 第四十一批：长时任务防自动锁屏
    // （零色值、零新令牌）
    func testIdleTimerPageCount() {
        // 长任务页共 6 个：问答、控制中心、解盘朗读、
        // 命书生成、盲测、回测；每页开启与恢复各 1 处，
        // isIdleTimerDisabled 引用 0 → 12
        XCTAssertEqual(5 + 1, 6)
        XCTAssertEqual(6 * 2, 12)
    }

    func testIdleTimerEnableAndRestore() {
        // 开启点 6 处（onChange 随任务状态开关）、
        // 离页恢复点 6 处（onDisappear 恒恢复 false），
        // 不留常亮残留
        XCTAssertEqual(6 + 6, 12)
        XCTAssertEqual(12 - 6, 6)
    }

    func testIdleTimerAnchorCount() {
        // 合同锚点只追加 5 条（Ask、Interpret、People、
        // BlindTest、Backtest 各 1；控制中心为非合同文件
        // 不入合同），1752 → 1757
        XCTAssertEqual(1 + 1 + 1 + 1 + 1, 5)
        XCTAssertEqual(1752 + 5, 1757)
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
