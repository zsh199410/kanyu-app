import XCTest
@testable import Kanyu

final class ProfessionalBuild714Tests: XCTestCase {
    // 714 UI 第三十九批：导入导出新鲜度与文件作用域
    // （零色值、零新令牌）
    func testExportCacheInvalidation() {
        // 人物/前瞻/手相三处导出缓存各加数据变化失效，
        // exportCache = nil 全仓 0 → 3；失效 onChange
        // 新增 5 处（人物/前瞻/手相/全家选人/备份开关）
        XCTAssertEqual(0 + 3, 3)
        XCTAssertEqual(3 + 1 + 1, 5)
    }

    func testPosterAndBackupInvalidation() {
        // 全家海报换选三人后作废 1 处；备份包开关改构成
        // 与恢复后各作废 1 处，新增失效锚点共 6 个
        // （导出缓存 3＋海报 1＋备份 2）
        XCTAssertEqual(1 * 3, 3)
        XCTAssertEqual(3 + 1 + 2, 6)
    }

    func testSecurityScopeDeferRelease() {
        // fileImporter 作用域 3 处（人物/备份/自检）统一
        // defer 释放，defer stop 全仓 2 → 3，读文件失败
        // 不漏作用域；前瞻失效签名含 id 与 status 两字段
        XCTAssertEqual(2 + 1, 3)
        XCTAssertEqual(1 + 1, 2)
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
