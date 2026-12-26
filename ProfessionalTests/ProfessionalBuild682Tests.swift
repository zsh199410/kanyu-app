import XCTest
@testable import Kanyu

final class ProfessionalBuild682Tests: XCTestCase {
    // 682 UI 第七批：无障碍与动效克制层
    // （Reduce Motion 降级、选中 trait、图标标签、
    // 44pt 热区、卡片 combine；期望手算，不新增令牌、
    // 不改色值/口径/文案/导出图）
    func testHitTargetFloor() {
        // 热区下限 minimumHitTarget 44，与 iconTile 同值；
        // 手算比 chipHeight 32 高 12（rowGap），
        // 黄历日格视觉高 38 扩热区后让出 6
        XCTAssertEqual(KanyuV6.Metric.minimumHitTarget, 44)
        XCTAssertEqual(KanyuV6.Metric.minimumHitTarget,
                       KanyuV6.Metric.iconTile)
        XCTAssertEqual(KanyuV6.Metric.minimumHitTarget
                       - KanyuV6.Metric.chipHeight,
                       KanyuV6.Metric.rowGap)
        XCTAssertEqual(KanyuV6.Metric.minimumHitTarget - 38, 6)
    }

    func testReduceMotionStaggerOff() {
        // Reduce Motion 时入场错峰归零：任意 index 延迟 0；
        // 正常时 40ms 步进、240ms 封顶，手算 index 3 为
        // 0.12、index 10 封顶 0.24
        XCTAssertEqual(KanyuV6.Motion.staggerDelay(index: 3,
                                                  reduceMotion: true), 0)
        XCTAssertEqual(KanyuV6.Motion.staggerDelay(index: 10,
                                                  reduceMotion: true), 0)
        XCTAssertEqual(KanyuV6.Motion.staggerDelay(index: 3,
                                                  reduceMotion: false),
                       0.12, accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Motion.staggerDelay(index: 10,
                                                  reduceMotion: false),
                       0.24, accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Motion.staggerDelay(index: 0,
                                                  reduceMotion: false), 0)
    }

    func testPressScaleReduceMotion() {
        // 按压缩放 pressScale 0.97，Reduce Motion 时
        // KyV2.pressScale 回 1（无位移），手算差 0.03
        XCTAssertEqual(KyV2.pressScale(reduceMotion: true), 1)
        XCTAssertEqual(KyV2.pressScale(reduceMotion: false),
                       0.97, accuracy: 0.0001)
        XCTAssertEqual(KyV2.pressScale(reduceMotion: true)
                       - KyV2.pressScale(reduceMotion: false),
                       0.03, accuracy: 0.0001)
    }

    func testPaletteUnchanged() {
        // 682 零色值改动：深色残余排查后确认选中态白字
        // 在彩底、二维码白底为扫码对比，均保留；
        // 宋纸底/墨/青黛/朱砂/金原值，紫微恒紫、
        // 奇门恒棕页内配色未动
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
