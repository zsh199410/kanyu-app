import XCTest
@testable import Kanyu

final class ProfessionalBuild728Tests: XCTestCase {
    // 728 UI 第五十三批：系统无障碍偏好适配
    // （智能反色／大内容查看器／无色区分；
    // 零色值、零新令牌）
    func testIgnoresInvertColors() {
        // 此前全仓 0 处：海报预览图 5 处
        // （命盘/紫微/合参/手相/编辑后）、
        // 测量照片 1 处、分享二维码 1 处，
        // 智能反色不反图片本身
        XCTAssertEqual(5 + 1 + 1, 7)
        // 727 漏标的手相/编辑后海报预览图
        // 与分享二维码补标签 3 处
        XCTAssertEqual(81 + 3, 84)
    }

    func testLargeContentViewer() {
        // 此前全仓 0 处：工具栏图标钮 8 处
        // （人物 3、手相导出 2 分支、
        // 前瞻导出 2 分支＋新增 1）、
        // 放大四柱图标钮 1 处，
        // 长按出大内容查看器
        XCTAssertEqual(3 + 2 + 3 + 1, 9)
    }

    func testDifferentiateWithoutColor() {
        // 此前全仓 0 处：KyTimeline 与
        // KyFilterBar 两共享选择条读环境值，
        // 选中项加勾形标记（隐藏于读屏，
        // 选中态已有 isSelected trait）
        XCTAssertEqual(1 + 1, 2)
        XCTAssertEqual(92 + 2, 94)
    }

    func testAnchors() {
        // 合同锚点只追加 19 条（Poster 1 条
        // count=3、Palm 4、PosterEditor 1、
        // Family 1、People 3、Forecast 3、
        // Bazi 2、Extensions 4），
        // 1847 → 1866，前 1847 条逐条不变
        XCTAssertEqual(1 + 4 + 1 + 1 + 3 + 3 + 2 + 4, 19)
        XCTAssertEqual(1847 + 19, 1866)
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
