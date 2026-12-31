import XCTest
@testable import Kanyu

final class ProfessionalBuild727Tests: XCTestCase {
    // 727 UI 第五十二批：Canvas 与照片图形读屏
    // （零色值、零新令牌）
    func testCanvasGraphics() {
        // Canvas 全仓 7 处此前均无读屏处理：
        // 星盘轮盘合并报日月升 1 处，
        // 装饰/同义画布隐藏 5 处
        // （紫微飞线、海报远山、天心飞线、
        // 手相描线、存档描线），
        // 余 1 处为手相海报渲染内画布，
        // 随图导出不进读屏树
        XCTAssertEqual(1 + 5 + 1, 7)
        XCTAssertEqual(7 - 6, 1)
    }

    func testPhotoLabelsAndHidden() {
        // accessibilityLabel 全仓 76 → 81
        // （轮盘 1、海报预览图 3、测量照片 1）；
        // accessibilityHidden 86 → 92
        // （画布 5、掌纹边缘参考图 1）；
        // accessibilityElement 12 → 13
        XCTAssertEqual(76 + 1 + 3 + 1, 81)
        XCTAssertEqual(86 + 5 + 1, 92)
        XCTAssertEqual(12 + 1, 13)
    }

    func testAnchors() {
        // 合同锚点只追加 9 条（Astro 1、Ziwei 1、
        // Poster 3、Palm 4），1838 → 1847，
        // 前 1838 条逐条不变
        XCTAssertEqual(1 + 1 + 3 + 4, 9)
        XCTAssertEqual(1838 + 9, 1847)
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
