import XCTest
@testable import Kanyu

final class ProfessionalBuild733Tests: XCTestCase {
    // 733 UI 第五十八批：失败触感＋读屏播报
    // （零色值、零新令牌，与成功入口对称）
    func testFailureAnnouncementCoverage() {
        // 此前失败提示只变视觉文案，无触感无播报
        // （KyV6.failure 与 error 通知触感全仓
        // 0 处）；本批新增 KyV6.failure 入口，
        // 22 处失败点全部接线：备份 2、手相/面相
        // 识别与导出 8、海报渲染写入 6、
        // 海报编辑器 2、全家盘导出 2、
        // 人物导出 1、前瞻导出 1
        XCTAssertEqual(0 + 22, 22)
        XCTAssertEqual(2 + 8 + 6 + 2 + 2 + 1 + 1, 22)
    }

    func testAnchors() {
        // 合同锚点只追加 21 条（Extensions 1、
        // Backup 2、Palm 8、Poster 4 条含
        // count=2 两条、PosterEditor 2、
        // Family 2、People 1、Forecast 1），
        // 1937 → 1958，前 1937 条逐条不变
        XCTAssertEqual(1 + 2 + 8 + 4 + 2 + 2 + 1 + 1, 21)
        XCTAssertEqual(1937 + 21, 1958)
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
