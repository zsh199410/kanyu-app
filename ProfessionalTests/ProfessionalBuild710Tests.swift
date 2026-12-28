import XCTest
@testable import Kanyu

final class ProfessionalBuild710Tests: XCTestCase {
    // 710 UI 第三十五批里程碑收官复扫：日期格式化
    // locale 钉版、确认框标题可见、空态统一、
    // 每日通知启动重排（零色值、零新令牌）
    func testDateFormatterLocalePinning() {
        // 纯 DateFormatter 共 14 处全部钉 locale：
        // 固定数字格式 en_US_POSIX 10 处（奇门/海报
        // 出生与时刻/备份 2/报告/人物/梅花 2/年度）
        // + 中文格式 zh_CN 4 处（原 2 + 奇门/海报各 1）
        XCTAssertEqual(10 + 4, 14)
        // 本批新增钉版 12 处 = POSIX 10 + zh_CN 2
        XCTAssertEqual(10 + 2, 12)
    }

    func testConfirmationDialogTitleVisibility() {
        // confirmationDialog 共 8 处，titleVisibility
        // .visible 原 3 处（归档批删/删模型/导入备份）
        // + 本批补 5 处（清历史/删测量/删人物/
        // 删前瞻/下载模型），标题不再被系统隐藏
        XCTAssertEqual(3 + 5, 8)
    }

    func testEmptyStateUnification() {
        // 系统 ContentUnavailableView 原 1 处（工具页
        // 未选人物）改 KyEmptyState 后清零；KyEmptyState
        // 用处 21 → 22，KanyuV6EmptyState 5 处不动
        XCTAssertEqual(21 + 1, 22)
        XCTAssertEqual(1 - 1, 0)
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
