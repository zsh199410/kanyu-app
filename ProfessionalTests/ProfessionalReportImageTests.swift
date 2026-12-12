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
