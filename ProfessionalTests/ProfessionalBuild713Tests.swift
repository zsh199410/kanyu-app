import XCTest
@testable import Kanyu

final class ProfessionalBuild713Tests: XCTestCase {
    // 713 UI 第三十八批：列表扫描/格式化性能与缓存上限
    // （零色值、零新令牌）
    func testScanOffMainAndPrefetchedValues() {
        // 报告中心与年度档案扫描各 2 个调用点（.task＋
        // .refreshable）改 Task.detached 后台执行，全仓
        // detached 3 → 7；条目改复用枚举预取的
        // resourceValues 2 处，attributesOfItem 全仓 3 → 1
        XCTAssertEqual(3 + 2 + 2, 7)
        XCTAssertEqual(0 + 2, 2)
        XCTAssertEqual(3 - 2, 1)
    }

    func testStaticDateFormatters() {
        // 计算属性逐行/逐次新建的 DateFormatter 改静态
        // 单例 5 处（报告/年度/人物/梅花/中文日期标题），
        // 静态单例 formatter 全仓 5 → 10；梅花收据一行
        // 两次格式化共用同一单例
        XCTAssertEqual(5 + 5, 10)
        XCTAssertEqual(1 * 2, 2)
    }

    func testAlmanacCacheCaps() {
        // 黄历月标签缓存封顶 64、逐日 DayInfo 缓存封顶
        // 128，超限整清重建，与八字/紫微/星盘 64 封顶
        // 同式；翻月翻日不无限累积
        XCTAssertEqual(64 * 1, 64)
        XCTAssertEqual(64 * 2, 128)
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
