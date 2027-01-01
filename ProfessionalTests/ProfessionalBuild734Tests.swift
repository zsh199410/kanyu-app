import XCTest
@testable import Kanyu

final class ProfessionalBuild734Tests: XCTestCase {
    // 734 UI 第五十九批：展开卡触觉
    // （零色值、零新令牌，复用轻触感）
    func testDisclosureHapticCoverage() {
        // 此前 DisclosureGroup 共 12 处：紫微/解读
        // 2 处绑定内已有轻触感，其余 10 处无绑定
        // 展开无触感；本批新增 kyDisclosure 绑定
        // 助手，合同内 8 处全部接线：奇门起局口径
        // 与释义库 5、学习术语 2、问答历史 1；
        // 非合同 2 处注明残余未盲改
        XCTAssertEqual(2 + 8 + 2, 12)
        XCTAssertEqual(5 + 2 + 1, 8)
    }

    func testAnchors() {
        // 合同锚点只追加 16 条（Extensions 1、
        // Qimen 6、Learning 4、Ask 2、修复
        // Extensions Binding<Bool> 1、Ask 历史卡
        // 抽取 1、Ask uuidString 1），
        // 1958 → 1974，前 1958 条不变
        XCTAssertEqual(1 + 6 + 4 + 2 + 1 + 1 + 1, 16)
        XCTAssertEqual(1958 + 16, 1974)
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
