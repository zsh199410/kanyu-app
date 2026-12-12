import SwiftUI
import UIKit
import CoreGraphics

/// Render only the explicitly generated report PDF, with bounded output and no missing pages.
@MainActor
enum ProfessionalReportImageExport {
    enum Failure: Error { case invalidPDF, invalidPage, tooLarge, encodeFailed }
    struct ImagePart: Identifiable {
        let id: Int
        let pageRange: Range<Int>
        let url: URL
        let height: Int
    }

    static func render(pdf: URL, root: URL) throws -> [ImagePart] {
        guard let doc = CGPDFDocument(pdf as CFURL), (!doc.isEncrypted || doc.isUnlocked),
              (1...ProfessionalReportImagePlan.maxPages).contains(doc.numberOfPages) else { throw Failure.invalidPDF }
        let width = ProfessionalReportImagePlan.width
        var pages: [CGPDFPage] = []
        var heights: [Int] = []
        for i in 1...doc.numberOfPages {
            guard let page = doc.page(at: i) else { throw Failure.invalidPage }
            // The source is the app's own unrotated report PDF, not imported arbitrary PDFs.
            let box = page.getBoxRect(.mediaBox)
            guard page.rotationAngle == 0, box.width.isFinite, box.height.isFinite,
                  box.width > 0, box.height > 0 else { throw Failure.invalidPage }
            let h = ceil(Double(width) * Double(box.height / box.width))
            guard h.isFinite, h >= 1, h <= Double(ProfessionalReportImagePlan.maxHeight) else { throw Failure.invalidPage }
            pages.append(page)
            heights.append(Int(h))
        }
        let groups = try ProfessionalReportImagePlan.groups(heights: heights)
        let directory = root.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var result: [ImagePart] = []
        var totalBytes = 0
        do {
            for (index, group) in groups.enumerated() {
                let part: ImagePart = try autoreleasepool {
                    let format = UIGraphicsImageRendererFormat()
                    format.scale = 1
                    format.opaque = true
                    let size = CGSize(width: CGFloat(width), height: CGFloat(group.height))
                    let image = UIGraphicsImageRenderer(size: size, format: format).image { renderer in
                        let context = renderer.cgContext
                        context.setFillColor(UIColor.white.cgColor)
                        context.fill(CGRect(origin: .zero, size: size))
                        var top = CGFloat.zero
                        for i in group.range {
                            let h = CGFloat(heights[i])
                            context.saveGState()
                            context.translateBy(x: 0, y: top + h)
                            context.scaleBy(x: 1, y: -1)
                            let target = CGRect(x: 0, y: 0, width: CGFloat(width), height: h)
                            context.clip(to: target)
                            let transform = pages[i].getDrawingTransform(.mediaBox, rect: target, rotate: 0, preserveAspectRatio: true)
                            context.concatenate(transform)
                            context.drawPDFPage(pages[i])
                            context.restoreGState()
                            top += h
                        }
                    }
                    guard let data = image.pngData(), !data.isEmpty else { throw Failure.encodeFailed }
                    totalBytes += data.count
                    guard totalBytes <= 96_000_000 else { throw Failure.tooLarge }
                    let file = directory.appendingPathComponent("三术报告-\(index + 1).png")
                    try data.write(to: file, options: [.atomic, .completeFileProtection])
                    return ImagePart(id: index, pageRange: group.range, url: file, height: group.height)
                }
                result.append(part)
            }
            return result
        } catch {
            try? FileManager.default.removeItem(at: directory)
            throw error
        }
    }
}

@MainActor
struct ProfessionalReportImageView: View {
    let pdf: URL
    @State private var parts: [ProfessionalReportImageExport.ImagePart] = []
    @State private var message = ""
    @State private var busy = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("专业报告高清长图").font(KanyuV6.Typography.pageTitle)
                Text("从本次完整 PDF 按页转换为 1190 像素宽 PNG；过长自动分图，不缩小整篇、不省略页。生成后主动分享或存储到文件。")
                    .font(.footnote).foregroundStyle(Ky.sub)
                Button("生成 PNG 长图") { generate() }
                    .buttonStyle(KyPrimaryButton()).disabled(busy || !parts.isEmpty)
                if busy { ProgressView("正在渲染") }
                if !message.isEmpty { Text(message).font(.caption).foregroundStyle(Ky.sub) }
                ForEach(parts) { part in
                    VStack(alignment: .leading, spacing: 6) {
                        Text("长图 \(part.id + 1) · 第 \(part.pageRange.lowerBound + 1)–\(part.pageRange.upperBound) 页")
                            .font(.headline)
                        Text("1190 × \(part.height) px").font(.caption).foregroundStyle(Ky.sub)
                        ShareLink(item: part.url) { Label("分享 / 保存此长图", systemImage: "square.and.arrow.up") }
                            .buttonStyle(.bordered)
                    }.kyCard()
                }
                if !parts.isEmpty {
                    Button("清除本次临时长图", role: .destructive) {
                        guard let dir = parts.first?.url.deletingLastPathComponent() else { return }
                        do { try FileManager.default.removeItem(at: dir); parts = []; message = "" }
                        catch { message = "删除失败，请重试。" }
                    }.buttonStyle(.bordered)
                }
            }.padding(16)
        }.background(Ky.bg).navigationTitle("高清长图")
    }

    private func generate() {
        guard !busy, parts.isEmpty else { return }
        busy = true
        defer { busy = false }
        do {
            parts = try ProfessionalReportImageExport.render(pdf: pdf, root: FileManager.default.temporaryDirectory)
            message = "已生成 \(parts.count) 张，覆盖全部原 PDF 页面。"
        } catch {
            parts = []
            message = "无法完整生成长图（可能超出页数、尺寸或存储限制）。原 PDF 不受影响。"
        }
    }
}
