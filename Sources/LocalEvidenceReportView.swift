import SwiftUI
import UIKit
import CoreText

// Explicit export and explicit archive only; no automatic file creation.
@MainActor
struct LocalEvidenceReportView: View {
    let title: String
    let report: String
    var ownerID: UUID? = nil
    @State private var archived = false
    @State private var pdf: URL?
    @State private var error = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(title).font(KanyuV6.Typography.pageTitle).accessibilityAddTraits(.isHeader)
                Text("原生事实与 AI 筛选分开标注；分享由用户主动发起。")
                    .font(.footnote).foregroundStyle(Ky.sub)
                ShareLink(item: report) { Label("分享报告文本", systemImage: "square.and.arrow.up") }
                    .buttonStyle(.bordered).accessibilityHint("分享由你主动发起")
                Button("生成 PDF") {
                    do {
                        pdf = try Self.makePDF(title: title, report: report)
                        archived = false
                        error = ""
                    } catch {
                        pdf = nil
                        self.error = "PDF 生成失败，仍可分享完整文本。"
                    }
                }.buttonStyle(KyPrimaryButton()).accessibilityIdentifier("report.makePDF")
                if let pdf {
                    ShareLink(item: pdf) { Label("分享 PDF", systemImage: "doc.richtext") }
                        .buttonStyle(.bordered)
                    NavigationLink {
                        ProfessionalReportImageView(pdf: pdf)
                    } label: { Label("生成高清报告长图", systemImage: "photo.on.rectangle.angled") }
                        .buttonStyle(.bordered)
                    Button(archived ? "已保存至资料报告归档" : "保存至资料报告归档") {
                        do {
                            guard CGPDFDocument(pdf as CFURL)?.numberOfPages ?? 0 > 0 else { throw ExportError.incomplete }
                            _ = try EvidenceReportArchiveView.store().save(pdf: Data(contentsOf: pdf),
                                                                          title: title, ownerID: ownerID)
                            archived = true
                            error = ""
                        } catch {
                            self.error = "归档失败，原 PDF 仍可分享。"
                        }
                    }.buttonStyle(.bordered).disabled(archived)
                        .accessibilityHint(archived ? "已保存" : "主动保存到资料报告归档，按命主隔离")
                    NavigationLink("查看资料报告归档") { EvidenceReportArchiveView(ownerID: ownerID) }
                        .buttonStyle(.bordered)
                }
                if !error.isEmpty { Text(error).font(.caption).foregroundStyle(Ky.cinnabar) }
                Text(report).font(.body).lineSpacing(5).textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading).kyCard()
            }.padding(16)
        }
        .background(Ky.bg)
        .navigationTitle("资料报告").navigationBarTitleDisplayMode(.inline)
        .onChange(of: report) { _, _ in pdf = nil; archived = false; error = "" }
        .onChange(of: ownerID) { _, _ in pdf = nil; archived = false; error = "" }
    }

    private enum ExportError: Error { case incomplete }

    private static func makePDF(title: String, report: String) throws -> URL {
        let span = KyPerf.begin(.reportPDF)
        let page = CGRect(x: 0, y: 0, width: 595, height: 842)
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = 5
        let text = NSAttributedString(string: title + "\n\n" + report,
            attributes: [.font: UIFont.systemFont(ofSize: 13),
                         .foregroundColor: UIColor.black, .paragraphStyle: paragraph])
        defer { span.end(count: text.length) }
        let framesetter = CTFramesetterCreateWithAttributedString(text as CFAttributedString)
        let path = CGPath(rect: CGRect(x: 40, y: 44, width: 515, height: 754), transform: nil)
        var offset = 0
        let data = UIGraphicsPDFRenderer(bounds: page).pdfData { renderer in
            while offset < text.length {
                let frame = CTFramesetterCreateFrame(framesetter, CFRange(location: offset, length: 0), path, nil)
                let visible = CTFrameGetVisibleStringRange(frame)
                guard visible.length > 0, visible.location == offset else { break }
                renderer.beginPage()
                let context = renderer.cgContext
                context.saveGState()
                context.textMatrix = .identity
                context.translateBy(x: 0, y: page.height)
                context.scaleBy(x: 1, y: -1)
                CTFrameDraw(frame, context)
                context.restoreGState()
                offset += visible.length
            }
        }
        guard offset == text.length, !data.isEmpty else { throw ExportError.incomplete }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("三术资料-" + UUID().uuidString + ".pdf")
        try data.write(to: url, options: [.atomic, .completeFileProtection])
        return url
    }
}
