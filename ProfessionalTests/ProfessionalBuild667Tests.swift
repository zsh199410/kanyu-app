import XCTest
@testable import Kanyu

final class ProfessionalBuild667Tests: XCTestCase {
    // 667 UI 第五轮：小受保护页外壳令牌＋动效/空状态一致性
    // （期望手算）
    func testChromeAndMotionTokens() {
        // 页边距 pageInset=20（Astro/Yearly/Annual/Chenggu/
        // Classics/Family/Synastry 由 16 统一到 20）
        XCTAssertEqual(KanyuV6.Metric.pageInset, 20)
        // 节间距 spaceM=16（各页 LazyVStack 由 14 入 8pt 网格；
        // Meihua 原 16 仅令牌化、值不变）
        XCTAssertEqual(KanyuV6.Metric.spaceM, 16)
        // 间距阶梯：[4,8,12,16,24,32]
        XCTAssertEqual(KanyuV6.Metric.spacingScale,
                       [4, 8, 12, 16, 24, 32])
        // 入场 stagger：40ms 步进封顶 240ms（手算：
        // index1=0.04、index3=0.12、index10 封顶 0.24）
        XCTAssertEqual(KanyuV6.Motion.staggerDelay(index: 0,
                                                  reduceMotion: false), 0)
        XCTAssertEqual(KanyuV6.Motion.staggerDelay(index: 1,
                                                  reduceMotion: false), 0.04,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Motion.staggerDelay(index: 3,
                                                  reduceMotion: false), 0.12,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Motion.staggerDelay(index: 10,
                                                  reduceMotion: false), 0.24,
                       accuracy: 0.0001)
        // Reduce Motion 时 stagger 归零（空状态/卡片立即出现）
        XCTAssertEqual(KanyuV6.Motion.staggerDelay(index: 3,
                                                  reduceMotion: true), 0)
    }
}
