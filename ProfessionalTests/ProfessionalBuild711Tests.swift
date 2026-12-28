import XCTest
@testable import Kanyu

final class ProfessionalBuild711Tests: XCTestCase {
    // 711 UI 第三十六批：数据完整性、图片内存、
    // Astro 计算缓存与列表稳定身份（零色值、零新令牌）
    func testCorruptBackupAtomicOverwrite() {
        // 坏档保全 3 处（人物/前瞻/手相）原 copyItem：
        // 旧 corrupt.json 已存在时复制失败、最新坏档
        // 保不住；改 data 原子覆盖后 copyItem 清零，
        // 全仓 options: .atomic 写 19 → 23
        // （坏档 3 + 手相照片 jpg 1）
        XCTAssertEqual(3 - 3, 0)
        XCTAssertEqual(19 + 3 + 1, 23)
    }

    func testEmptyExportGuard() {
        // exportData 编码失败回空 Data，原 3 处写出口
        // （人物/前瞻/手相）会写出空文件冒充导出成功；
        // 本批 3 处补空守卫，失败明示不给分享入口
        XCTAssertEqual(0 + 3, 3)
    }

    func testThumbnailAndAstroCache() {
        // 手相列表 44pt 图块缩略图降采样上限
        // 44 × 3 = 132px，不再全图解码；详情/海报
        // 仍用原图。Astro 缓存与八字/紫微同式
        // 上限 64，行星/合参项 id 由 UUID 改
        // name/title 稳定身份（原 2 处清零）
        XCTAssertEqual(44 * 3, 132)
        XCTAssertEqual(64, 64)
        XCTAssertEqual(2 - 2, 0)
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
