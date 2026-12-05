import SwiftUI
import UIKit

// Service adapters own the actual model/download/knowledge-base work. This UI never simulates completion.
public enum XL14ModelState {
    case notInstalled, downloading(Double?), verifying, ready, generating, unavailable(String), failed(String)
    public var description: String {
        switch self { case .notInstalled: return "模型未安装"; case .downloading: return "模型下载中"; case .verifying: return "完整性校验中"; case .ready: return "模型已就绪"; case .generating: return "正在推理"; case .unavailable(let message): return message; case .failed(let message): return message }
    }
}
public struct XL14ModelPanel: View {
    let name: String; let state: XL14ModelState; let knowledgeCount: Int?; let install: () -> Void; let cancel: () -> Void; let retry: () -> Void; let openKnowledge: () -> Void
    public init(name: String, state: XL14ModelState, knowledgeCount: Int?, install: @escaping () -> Void, cancel: @escaping () -> Void, retry: @escaping () -> Void, openKnowledge: @escaping () -> Void) { self.name = name; self.state = state; self.knowledgeCount = knowledgeCount; self.install = install; self.cancel = cancel; self.retry = retry; self.openKnowledge = openKnowledge }
    public var body: some View {
        XL14Glass(page: .home) {
            VStack(alignment: .leading, spacing: 10) {
                Label(name, systemImage: "cpu").font(.headline)
                Text(state.description).font(.subheadline)
                switch state {
                case .notInstalled: XL14Action("导入或下载模型", symbol: "arrow.down.circle", page: .home, action: install)
                case .downloading(let fraction):
                    if let fraction, fraction.isFinite, (0...1).contains(fraction) { ProgressView(value: fraction) } else { ProgressView() }
                    XL14Action("取消下载", symbol: "xmark", page: .home, action: cancel)
                case .verifying, .generating:
                    ProgressView(); XL14Action("取消", symbol: "xmark", page: .home, action: cancel)
                case .ready: Label("可以发起解读", systemImage: "checkmark.circle").font(.subheadline)
                case .failed, .unavailable: XL14Action("重试", symbol: "arrow.clockwise", page: .home, action: retry)
                }
                XL14Action(knowledgeCount.map { "知识库 · \($0) 项" } ?? "知识库 · 待确认", symbol: "books.vertical", page: .home, action: openKnowledge)
            }.frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
public struct XL14ReportArt: View {
    let imageName: String; let title: String; let metadata: [String]
    public init(imageName: String, title: String, metadata: [String]) { self.imageName = imageName; self.title = title; self.metadata = metadata }
    public var body: some View {
        ZStack(alignment: .bottomLeading) {
            GeometryReader { g in Image(imageName).resizable().scaledToFill().frame(width: g.size.width, height: g.size.height).clipped() }.accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 8) { Text(title).font(.system(.largeTitle, design: .serif).weight(.bold)); ForEach(Array(metadata.enumerated()), id: \.offset) { _, item in Text(item).font(.subheadline) } }.foregroundStyle(XL14Palette.ivory).padding(24).frame(maxWidth: .infinity, alignment: .leading).background(.black.opacity(0.72))
        }.aspectRatio(2.0/3, contentMode: .fit).clipped()
    }
}
// One page only: use existing report paginator for report body; do not silently rasterize long reports.
@MainActor public enum XL14CoverPDF {
    public static func write<V: View>(cover: V, to url: URL) throws {
        let size = CGSize(width: 595.28, height: 841.89)
        let renderer = ImageRenderer(content: cover.frame(width: size.width, height: size.height))
        renderer.proposedSize = ProposedViewSize(size)
        var generated: Data?
        renderer.render { _, render in
            generated = UIGraphicsPDFRenderer(bounds: CGRect(origin: .zero, size: size)).pdfData { context in
                context.beginPage(); let cg = context.cgContext; cg.saveGState(); cg.translateBy(x: 0, y: size.height); cg.scaleBy(x: 1, y: -1); render(cg); cg.restoreGState()
            }
        }
        guard let generated, !generated.isEmpty else { throw CocoaError(.fileWriteUnknown) }
        try generated.write(to: url, options: .atomic)
    }
}
