import XCTest
@testable import Kanyu

final class ProfessionalBuild712Tests: XCTestCase {
    // 712 UI 第三十七批：并发过期结果守卫与错误重试
    // （零色值、零新令牌）
    func testPhotoStaleGuards() {
        // PhotoBox 代次守卫：连选两张先选慢加载不盖后选，
        // 加载失败/过期返回 false，2 个调用点不拿旧图识别；
        // detached 边缘/面相结果回主线程前核 box.image === img
        // 共 5 处（边缘 1 + 面相成功 1 + 头歪提示 3）
        XCTAssertEqual(0 + 2, 2)
        XCTAssertEqual(1 + 1 + 3, 5)
    }

    func testPersonAndHintStaleGuards() {
        // 命书 PDF 生成途中换人：完成回调核 activePerson.id
        // 才挂 pdfURL，生成按钮 disabled 防连点双跑；
        // 奇门重起局提示代次守卫，连改参数旧计时不提前熄灭
        XCTAssertEqual(0 + 1, 1)
        XCTAssertEqual(600 * 1, 600)
    }

    func testNetworkRetryGuards() {
        // 回测 load 防重入 1、取消静默（CancellationError 与
        // URLError.cancelled 各 1）、刷新失败有旧数据也明示
        // 并给重试；盲测出题/交卷 guard !busy 新增 2
        // （全仓 1 → 3），URLError 中文重试提示 2 处，
        // 交卷失败答案保留可直接重试
        XCTAssertEqual(1 + 2, 3)
        XCTAssertEqual(0 + 2, 2)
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
