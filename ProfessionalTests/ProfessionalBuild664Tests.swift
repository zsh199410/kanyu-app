import XCTest
@testable import Kanyu

final class ProfessionalBuild664Tests: XCTestCase {
    // 664 UI 第二轮：五屏节奏令牌（期望手算）
    func testModuleRhythmTokens() {
        // 节间距 spaceM=16（8pt 网格），页边距 pageInset=20
        XCTAssertEqual(KanyuV6.Metric.spaceM, 16)
        XCTAssertEqual(KanyuV6.Metric.pageInset, 20)
        // 间距阶梯严格递增：4<8<12<16<24<32
        let scale = KanyuV6.Metric.spacingScale
        XCTAssertEqual(scale, [4, 8, 12, 16, 24, 32])
    }
}
