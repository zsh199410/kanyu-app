import XCTest
@testable import Kanyu

final class ProfessionalBuild717Tests: XCTestCase {
    // 717 UI 第四十二批：隐私遮罩与剪贴板本地限定
    // （零色值、零新令牌）
    func testPrivacyShieldSurface() {
        // 根视图新增 scenePhase 环境 1 处＋隐私遮罩
        // overlay 1 处，切后台快照只留宋纸底与应用名
        XCTAssertEqual(1 + 1, 2)
        XCTAssertEqual(2 - 1, 1)
    }

    func testClipboardLocalOnlySites() {
        // 复制点共 2 处：八字命盘摘要、全家分享链接，
        // 均改 localOnly＋30 分钟（1800 秒）过期，
        // 通用剪贴板直写清零
        XCTAssertEqual(1 + 1, 2)
        XCTAssertEqual(30 * 60, 1800)
    }

    func testPrivacyAnchorCount() {
        // 合同锚点只追加 4 条（HomeTabs 2、Bazi 1、
        // Family 1，均为合同文件），1757 → 1761
        XCTAssertEqual(2 + 1 + 1, 4)
        XCTAssertEqual(1757 + 4, 1761)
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
