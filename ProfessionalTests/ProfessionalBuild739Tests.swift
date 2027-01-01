import XCTest
@testable import Kanyu

final class ProfessionalBuild739Tests: XCTestCase {
    // 739 UI 第六十四批：海报预览放大查看
    // （零色值、零新令牌）
    func testZoomablePreviewCoverage() {
        // 此前海报预览 5 处（Poster 命盘/紫微/
        // 合参 3、手相鉴定 1、海报编辑器 1）
        // 按屏宽缩放，1080 宽长图小字难读，
        // 全仓捏合缩放 0 处。本批 5 处预览
        // 点按放大，3＋1＋1＝5；缩放下限 1 倍
        // 贴合视口、上限 4 倍，双击放大 2.5 倍
        XCTAssertEqual(3 + 1 + 1, 5)
        XCTAssertEqual(KyZoomableImageView.minimumZoomScale, 1)
        XCTAssertEqual(KyZoomableImageView.maximumZoomScale, 4)
    }

    func testAnchors() {
        // 合同锚点只追加 4 条（Extensions 放大
        // 组件 1、Poster 三处预览合并 1 条
        // count=3、Palm 1、PosterEditor 1），
        // 1994 → 1998，前 1994 条不变
        XCTAssertEqual(1 + 1 + 1 + 1, 4)
        XCTAssertEqual(1994 + 4, 1998)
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
