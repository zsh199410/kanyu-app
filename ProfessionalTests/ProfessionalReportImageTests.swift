import XCTest
import UIKit
@testable import Kanyu

final class ProfessionalReportImageTests: XCTestCase {
    @MainActor
    func testFivePDFPagesAreRenderedIntoTwoPNGParts() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let pdf = root.appendingPathComponent("fixture.pdf")
        let bounds = CGRect(x: 0, y: 0, width: 595, height: 842)
        let data = UIGraphicsPDFRenderer(bounds: bounds).pdfData { renderer in
            for i in 1...5 {
                renderer.beginPage()
                ("报告第 \(i) 页" as NSString).draw(at: CGPoint(x: 40, y: 40),
                    withAttributes: [.font: UIFont.systemFont(ofSize: 20)])
            }
        }
        try data.write(to: pdf)
        let parts = try ProfessionalReportImageExport.render(pdf: pdf, root: root)
        XCTAssertEqual(parts.map(\.pageRange), [0..<4, 4..<5])
        XCTAssertEqual(parts.map(\.height), [6736, 1684])
        for part in parts {
            let image = try XCTUnwrap(UIImage(contentsOfFile: part.url.path)?.cgImage)
            XCTAssertEqual(image.width, 1190)
            XCTAssertEqual(image.height, part.height)
        }
    }
}

// MARK: - Build 661 长图证据链（预检 / 失败分类 / 分组边界 / 归档搜索）
extension ProfessionalReportImageTests {
    @MainActor
    func testPreflightMatchesRenderPlanForFivePages() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let pdf = root.appendingPathComponent("fixture.pdf")
        let bounds = CGRect(x: 0, y: 0, width: 595, height: 842)
        let data = UIGraphicsPDFRenderer(bounds: bounds).pdfData { renderer in
            for i in 1...5 {
                renderer.beginPage()
                ("报告第 \(i) 页" as NSString).draw(at: CGPoint(x: 40, y: 40),
                    withAttributes: [.font: UIFont.systemFont(ofSize: 20)])
            }
        }
        try data.write(to: pdf)
        let preflight = try ProfessionalReportImageExport.preflight(pdf: pdf)
        XCTAssertEqual(preflight.pageCount, 5)
        XCTAssertEqual(preflight.width, 1190)
        XCTAssertEqual(preflight.partCount, 2)
        XCTAssertEqual(preflight.groups.map(\.range), [0..<4, 4..<5])
        XCTAssertEqual(preflight.totalHeight, 6736 + 1684)
        // 预检分段必须与实际渲染逐段一致（证据链闭环）
        let parts = try ProfessionalReportImageExport.render(pdf: pdf, root: root)
        XCTAssertEqual(parts.map(\.pageRange), preflight.groups.map(\.range))
        XCTAssertEqual(parts.map(\.height), preflight.groups.map(\.height))
    }

    @MainActor
    func testPreflightClassifiesUnreadablePDF() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let pdf = root.appendingPathComponent("broken.pdf")
        try Data("not a pdf".utf8).write(to: pdf)
        XCTAssertThrowsError(try ProfessionalReportImageExport.preflight(pdf: pdf)) { error in
            XCTAssertEqual(error as? ProfessionalReportImageExport.Failure, .unreadablePDF)
        }
    }

    func testGroupingBoundaryExactFitAndOverflow() throws {
        // 恰好装满一段不拆、超 1px 即拆下一段，页码连续无缺漏
        let boundary = try ProfessionalReportImagePlan.groups(heights: [4096, 4096, 1])
        XCTAssertEqual(boundary, [.init(range: 0..<2, height: 8192), .init(range: 2..<3, height: 1)])
        XCTAssertEqual(boundary.flatMap { Array($0.range) }, [0, 1, 2])
        let exact = try ProfessionalReportImagePlan.groups(heights: [8192])
        XCTAssertEqual(exact, [.init(range: 0..<1, height: 8192)])
    }

    func testArchiveSearchMatchesTitleAndOwnerName() {
        XCTAssertTrue(EvidenceReportArchiveView.matches(title: "八字资料报告", ownerName: "张三", query: ""))
        XCTAssertTrue(EvidenceReportArchiveView.matches(title: "八字资料报告", ownerName: "张三", query: " 资料 "))
        XCTAssertTrue(EvidenceReportArchiveView.matches(title: "八字资料报告", ownerName: "张三", query: "张三"))
        XCTAssertFalse(EvidenceReportArchiveView.matches(title: "八字资料报告", ownerName: "张三", query: "李四"))
        XCTAssertFalse(EvidenceReportArchiveView.matches(title: "八字资料报告", ownerName: "张三", query: "紫微"))
    }
}
