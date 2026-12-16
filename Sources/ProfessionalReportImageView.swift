import SwiftUI
import UIKit
import CoreGraphics

/// Render only the explicitly generated report PDF, with bounded output and no missing pages.
@MainActor
enum ProfessionalReportImageExport {
    /// 失败分类：每类对应一种可核查的根因，文案直接给用户看，不再笼统报「无法生成」。
    enum Failure: Error, Equatable {
        case unreadablePDF                 // 文件打不开 / 不是有效 PDF（损坏）
        case lockedPDF                     // PDF 被加密锁定
        case emptyPDF                      // 0 页
        case tooManyPages(Int)             // 超过页数上限，附实际页数
        case missingPage(Int)              // 第 N 页取不到（1 起）
        case rotatedPage(Int, Int)         // 第 N 页旋转了 M 度（本报告应为未旋转）
        case invalidPageSize(Int)          // 第 N 页尺寸非有限 / 非正
        case pageTooTall(Int, Int)         // 第 N 页缩放后高 H px，超单段上限
        case groupingFailed                // 分段规划失败（预检已校验时不应发生）
        case tooLarge                      // PNG 总量超上限
        case encodeFailed(Int)             // 第 N 段 PNG 编码失败
        case outputUnavailable             // 临时目录建不出来
        case writeFailed(Int)              // 第 N 段写盘失败

        var userMessage: String {
            switch self {
            case .unreadablePDF: return "原 PDF 无法打开（文件可能已损坏），未生成长图。"
            case .lockedPDF: return "原 PDF 已加密锁定，无法转换为长图。"
            case .emptyPDF: return "原 PDF 没有页面，无法生成长图。"
            case .tooManyPages(let count):
                return "原 PDF 共 \(count) 页，超过长图上限 \(ProfessionalReportImagePlan.maxPages) 页，未生成长图。"
            case .missingPage(let page): return "原 PDF 第 \(page) 页无法读取，未生成长图（不缺页凑数）。"
            case .rotatedPage(let page, let angle):
                return "原 PDF 第 \(page) 页旋转了 \(angle) 度，与报告生成格式不符，未生成长图。"
            case .invalidPageSize(let page): return "原 PDF 第 \(page) 页尺寸异常，未生成长图。"
            case .pageTooTall(let page, let height):
                return "原 PDF 第 \(page) 页缩放后高 \(height) px，超过单段上限 \(ProfessionalReportImagePlan.maxHeight) px，未生成长图。"
            case .groupingFailed: return "长图分段规划失败，未生成长图。"
            case .tooLarge: return "长图总量超过大小上限，未生成完整长图。"
            case .encodeFailed(let part): return "第 \(part) 段长图编码失败，整批未保留（不缺段凑数）。"
            case .outputUnavailable: return "临时存储不可用，未生成长图。"
            case .writeFailed(let part): return "第 \(part) 段长图保存失败，整批未保留（不缺段凑数）。"
            }
        }
    }
    struct ImagePart: Identifiable {
        let id: Int
        let pageRange: Range<Int>
        let url: URL
        let height: Int
    }
    /// 渲染前预检结果：只读页框与分段规划，不实际渲染、不占大内存。
    struct Preflight: Equatable {
        let pageCount: Int
        let width: Int
        let groups: [ProfessionalReportImagePlan.Group]
        var partCount: Int { groups.count }
        var totalHeight: Int { groups.reduce(0) { $0 + $1.height } }
    }

    /// 预检与渲染共用同一套校验，预检通过即渲染的页数/分段与预检一致。
    private static func inspect(pdf: URL) throws
        -> (pages: [CGPDFPage], heights: [Int], groups: [ProfessionalReportImagePlan.Group]) {
        guard let doc = CGPDFDocument(pdf as CFURL) else { throw Failure.unreadablePDF }
        guard doc.isUnlocked else { throw Failure.lockedPDF }
        guard doc.numberOfPages > 0 else { throw Failure.emptyPDF }
        guard doc.numberOfPages <= ProfessionalReportImagePlan.maxPages else {
            throw Failure.tooManyPages(doc.numberOfPages)
        }
        let width = ProfessionalReportImagePlan.width
        var pages: [CGPDFPage] = []
        var heights: [Int] = []
        for i in 1...doc.numberOfPages {
            guard let page = doc.page(at: i) else { throw Failure.missingPage(i) }
            // The source is the app's own unrotated report PDF, not imported arbitrary PDFs.
            let box = page.getBoxRect(.mediaBox)
            guard page.rotationAngle == 0 else { throw Failure.rotatedPage(i, Int(page.rotationAngle)) }
            guard box.width.isFinite, box.height.isFinite,
                  box.width > 0, box.height > 0 else { throw Failure.invalidPageSize(i) }
            let h = ceil(Double(width) * Double(box.height / box.width))
            guard h.isFinite, h >= 1 else { throw Failure.invalidPageSize(i) }
            guard h <= Double(ProfessionalReportImagePlan.maxHeight) else {
                throw Failure.pageTooTall(i, Int(h))
            }
            pages.append(page)
            heights.append(Int(h))
        }
        let groups: [ProfessionalReportImagePlan.Group]
        do { groups = try ProfessionalReportImagePlan.groups(heights: heights) }
        catch { throw Failure.groupingFailed }
        return (pages, heights, groups)
    }

    static func preflight(pdf: URL) throws -> Preflight {
        let inspected = try inspect(pdf: pdf)
        return Preflight(pageCount: inspected.heights.count,
                         width: ProfessionalReportImagePlan.width,
                         groups: inspected.groups)
    }

    static func render(pdf: URL, root: URL) throws -> [ImagePart] {
        let inspected = try inspect(pdf: pdf)
        let pages = inspected.pages
        let heights = inspected.heights
        let groups = inspected.groups
        let width = ProfessionalReportImagePlan.width
        let directory = root.appendingPathComponent(UUID().uuidString, isDirectory: true)
        do { try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true) }
        catch { throw Failure.outputUnavailable }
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
                    guard let data = image.pngData(), !data.isEmpty else { throw Failure.encodeFailed(index + 1) }
                    totalBytes += data.count
                    guard totalBytes <= 96_000_000 else { throw Failure.tooLarge }
                    let file = directory.appendingPathComponent("三术报告-\(index + 1).png")
                    do { try data.write(to: file, options: [.atomic, .completeFileProtection]) }
                    catch { throw Failure.writeFailed(index + 1) }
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

/// 658 长图生成历史（只记时刻/页数/段数，不存图片、不存标题）。
struct ReportImageHistoryEntry: Codable, Equatable, Identifiable {
    let date: Date
    let pageCount: Int
    let partCount: Int
    var id: Date { date }
    static func appending(_ entry: ReportImageHistoryEntry,
                          to history: [ReportImageHistoryEntry],
                          limit: Int = 5) -> [ReportImageHistoryEntry] {
        Array(([entry] + history).prefix(limit))
    }
}

@MainActor
struct ProfessionalReportImageView: View {
    let pdf: URL
    @State private var parts: [ProfessionalReportImageExport.ImagePart] = []
    @State private var preflight: ProfessionalReportImageExport.Preflight?
    @State private var message = ""
    @State private var busy = false
    @AppStorage("kanyu.reportImage.history") private var historyRaw = ""
    private var history: [ReportImageHistoryEntry] {
        (try? JSONDecoder().decode([ReportImageHistoryEntry].self,
                                   from: Data(historyRaw.utf8))) ?? []
    }

    var body: some View {
        ScrollViewReader { proxy in
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("专业报告高清长图").font(KanyuV6.Typography.pageTitle).accessibilityAddTraits(.isHeader)
                Text("从本次完整 PDF 按页转换为 1190 像素宽 PNG；过长自动分图，不缩小整篇、不省略页。生成后主动分享或存储到文件。")
                    .font(.footnote).foregroundStyle(Ky.sub)
                if let preflight {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("预检通过：共 \(preflight.pageCount) 页 → \(preflight.partCount) 段长图（\(preflight.width) px 宽，总高 \(preflight.totalHeight) px）")
                            .font(.subheadline).fontWeight(.semibold)
                        ForEach(Array(preflight.groups.enumerated()), id: \.offset) { index, group in
                            Text("第 \(index + 1) / \(preflight.partCount) 段：第 \(group.range.lowerBound + 1)–\(group.range.upperBound) 页 · \(preflight.width) × \(group.height) px")
                                .font(.caption).foregroundStyle(Ky.sub)
                        }
                    }.kyCard()
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel("预检通过，共 \(preflight.pageCount) 页，分 \(preflight.partCount) 段")
                }
                Button("生成 PNG 长图") { generate() }
                    .buttonStyle(KyPrimaryButton()).disabled(busy || !parts.isEmpty || preflight == nil)
                    .accessibilityHint("按页转换完整 PDF，过长自动分图，不省略页")
                    .accessibilityIdentifier("reportImage.generate")
                if busy { ProgressView("正在渲染").accessibilityLabel("正在渲染长图") }
                if !message.isEmpty { Text(message).font(.caption).foregroundStyle(Ky.sub) }
                if parts.count > 1 {
                    // 659 目录锚点：点段号滚动到该段预览。
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(parts) { part in
                                Button("第 \(part.id + 1) 段") {
                                    withAnimation { proxy.scrollTo(part.id, anchor: .top) }
                                }.buttonStyle(.bordered).font(.caption)
                                    .accessibilityLabel("跳到长图第 \(part.id + 1) 段")
                            }
                        }
                    }
                }
                ForEach(parts) { part in
                    VStack(alignment: .leading, spacing: 6) {
                        Text("长图 \(part.id + 1) / 共 \(parts.count) 段 · 第 \(part.pageRange.lowerBound + 1)–\(part.pageRange.upperBound) 页（全篇共 \(preflight?.pageCount ?? part.pageRange.upperBound) 页）")
                            .font(.headline)
                        Text("1190 × \(part.height) px").font(.caption).foregroundStyle(Ky.sub)
                        // 659 分段预览缩略（只读临时 PNG，点分享保存原图）。
                        if let image = UIImage(contentsOfFile: part.url.path) {
                            Image(uiImage: image).resizable().scaledToFit()
                                .frame(maxHeight: 220).clipped()
                                .overlay(RoundedRectangle(cornerRadius: 8)
                                    .stroke(Ky.line, lineWidth: 0.7))
                                .accessibilityLabel("长图第 \(part.id + 1) 段预览缩略图")
                        }
                        ShareLink(item: part.url) { Label("分享 / 保存此长图", systemImage: "square.and.arrow.up") }
                            .buttonStyle(.bordered)
                            .accessibilityLabel("分享或保存长图 \(part.id + 1)，第 \(part.pageRange.lowerBound + 1) 至 \(part.pageRange.upperBound) 页")
                    }.kyCard().id(part.id)
                }
                if !history.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("最近生成记录（只记页数段数，图片为临时文件）")
                            .font(.caption).foregroundStyle(Ky.sub)
                        ForEach(history) { entry in
                            Text("\(entry.date.formatted(date: .abbreviated, time: .shortened)) · \(entry.pageCount) 页 → \(entry.partCount) 段")
                                .font(.caption).foregroundStyle(Ky.sub)
                        }
                        Button("清除生成记录") { historyRaw = "" }
                            .buttonStyle(.borderless).font(.caption)
                    }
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
            .onAppear { runPreflight() }
        }
    }

    private func runPreflight() {
        guard preflight == nil, parts.isEmpty else { return }
        do { preflight = try ProfessionalReportImageExport.preflight(pdf: pdf) }
        catch let failure as ProfessionalReportImageExport.Failure {
            message = failure.userMessage + "原 PDF 不受影响。"
        } catch {
            message = "长图预检未通过，未生成长图。原 PDF 不受影响。"
        }
    }

    private func generate() {
        guard !busy, parts.isEmpty, preflight != nil else { return }
        let span = KyPerf.begin(.reportImage) // Build 660 只加日志行；661 预检/失败分类改此文件时保留
        defer { span.end(count: parts.count) }
        busy = true
        defer { busy = false }
        do {
            parts = try ProfessionalReportImageExport.render(pdf: pdf, root: FileManager.default.temporaryDirectory)
            message = "已生成 \(parts.count) 段（共 \(parts.count) 段），覆盖全部 \(preflight?.pageCount ?? 0) 页，无缺页。"
            let entry = ReportImageHistoryEntry(date: Date(),
                                                pageCount: preflight?.pageCount ?? 0,
                                                partCount: parts.count)
            if let data = try? JSONEncoder().encode(
                ReportImageHistoryEntry.appending(entry, to: history)) {
                historyRaw = String(decoding: data, as: UTF8.self)
            }
        } catch let failure as ProfessionalReportImageExport.Failure {
            parts = []
            message = failure.userMessage + "原 PDF 不受影响。"
        } catch {
            parts = []
            message = "无法完整生成长图。原 PDF 不受影响。"
        }
    }
}
