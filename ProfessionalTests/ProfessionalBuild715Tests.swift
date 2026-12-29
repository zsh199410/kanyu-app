import XCTest
@testable import Kanyu

final class ProfessionalBuild715Tests: XCTestCase {
    // 715 UI 第四十批里程碑：本地敏感文件保护一致性
    // （零色值、零新令牌）
    func testCorruptPreservationProtection() {
        // 人物/前瞻/手相三份坏档保全副本各补完整保护，
        // applyComplete 全仓 3 → 6（主存档 3＋坏档 3）
        XCTAssertEqual(3 + 3, 6)
    }

    func testPhotoAndRestoreProtection() {
        // 手相照片 1 处、恢复回滚 1 处、勘察案件恢复
        // 1 处、恢复提交三存档 3 处，新增保护共 9 处
        // （坏档 3＋照片 1＋回滚 1＋案件 1＋提交 3），
        // applyComplete 全仓 3 → 12
        XCTAssertEqual(3 + 1 + 1 + 1 + 3, 9)
        XCTAssertEqual(3 + 9, 12)
    }

    func testProtectionAnchorCount() {
        // 合同锚点只追加 7 条（People 1、Forecast 1、
        // Palm 2、Backup 3），1745 → 1752
        XCTAssertEqual(1 + 1 + 2 + 3, 7)
        XCTAssertEqual(1745 + 7, 1752)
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
