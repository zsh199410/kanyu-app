import SwiftUI
import UIKit
import Photos

// MARK: - 海报编辑器基础版（G13，Insight 第 3 批；2026-11-09 精简：只留宋纸青黛一款）
// 换字（标题／落款副标文案）＋换色（品牌色板内 4 档强调色）；款式选择器已随砍款去掉，编辑器只出宋纸青黛。
// 导出走 PosterSheetView 同款渲染路径（ImageRenderer，scale 2.0，540pt 画布 → 1080 宽 PNG），
// 文件名后缀走 PosterStyle.fileSuffix，与既有海报同规格；结论内容只取 PosterView 既有解盘，一字不动。
// 入口：PosterSheetView 内「打开海报编辑器」按钮，以 .sheet 弹出（禁 fullScreenCover）。
// 文案须经「应用并预览」才进入渲染，避免每敲一字重渲染一次长图。

/// 品牌强调色（只取既有品牌色板内的 4 档，不引入新色、不加阴影）。
enum PosterAccent: String, CaseIterable, Identifiable {
    case cinnabar = "朱砂红"
    case qingdai = "青黛"
    case gold = "雅金"
    case ink = "墨色"

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .cinnabar:
            return Color(red: 0.604, green: 0.165, blue: 0.133)
        case .qingdai:
            return Color(red: 0.153, green: 0.306, blue: 0.361)
        case .gold:
            return Color(red: 0.62, green: 0.47, blue: 0.18)
        case .ink:
            return Color(red: 0.18, green: 0.165, blue: 0.15)
        }
    }
}

struct PosterEditorView: View {
    let chart: BaziChart
    let name: String

    @Environment(\.dismiss) private var dismiss
    @State private var style: PosterStyle = .songQingdai
    @State private var accent: PosterAccent = .qingdai
    @State private var titleDraft: String = ""
    @State private var subtitleDraft: String = ""
    @State private var appliedTitle: String = ""
    @State private var appliedSubtitle: String = ""
    @State private var previewImage: UIImage?
    @State private var fileURL: URL?
    @State private var renderKey: String
    @State private var saveMessage: String?
    @State private var renderError: String?
    @State private var renderRequestID = UUID()
    private enum Field { case title, subtitle }
    @FocusState private var focusedField: Field?

    init(chart: BaziChart, name: String) {
        self.chart = chart
        self.name = name
        _renderKey = State(initialValue: PosterStyle.songQingdai.rawValue + "-" + PosterAccent.qingdai.rawValue + "--")
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: KanyuV6.Metric.cardGap) {
                    Picker("海报款式".scriptConverted, selection: $style) {
                        ForEach(PosterStyle.allCases, id: \.self) { option in
                            Text(option.rawValue.scriptConverted).tag(option)
                        }
                    }
                    .pickerStyle(.menu).tint(Ky.qingdai)
                    .sensoryFeedback(.selection, trigger: style)
                    .onChange(of: style) { _, _ in
                        fileURL = nil
                        previewImage = nil
                        saveMessage = nil
                        refreshRenderKey()
                    }
                    Text("换色：强调色（品牌色板内）".scriptConverted)
                        .font(KanyuV6.Typography.sectionTitle).foregroundStyle(Ky.ink)
                    Picker("强调色".scriptConverted, selection: $accent) {
                        ForEach(PosterAccent.allCases) { a in
                            Text(a.rawValue.scriptConverted).tag(a)
                        }
                    }
                    .pickerStyle(.segmented).tint(Ky.qingdai)
                    .sensoryFeedback(.selection, trigger: accent)
                    .disabled(style == .xuanye)
                    .onChange(of: accent) { _, _ in
                        fileURL = nil
                        previewImage = nil
                        refreshRenderKey()
                    }

                    Text("换字：标题与落款副标".scriptConverted)
                        .font(KanyuV6.Typography.sectionTitle).foregroundStyle(Ky.ink)
                    TextField("标题文案（留空则用人物名）".scriptConverted, text: $titleDraft)
                        .submitLabel(.next)
                        .focused($focusedField, equals: .title)
                        .onSubmit { focusedField = .subtitle }
                        .autocorrectionDisabled()
                        .kyFormField()
                    TextField("落款副标（留空则用既有副标）".scriptConverted, text: $subtitleDraft)
                        .submitLabel(.done)
                        .focused($focusedField, equals: .subtitle)
                        .onSubmit { focusedField = nil }
                        .autocorrectionDisabled()
                        .kyFormField()
                    Button("应用并预览".scriptConverted) {
                        appliedTitle = titleDraft
                        appliedSubtitle = subtitleDraft
                        fileURL = nil
                        previewImage = nil
                        refreshRenderKey()
                    }
                    .buttonStyle(KyPrimaryButton())

                    Text("导出与既有海报同规格：1080 宽 PNG，scale 2.0；只改标题、副标与强调色，结论内容不动。".scriptConverted)
                        .font(.caption)
                        .foregroundStyle(Ky.sub)

                    if let renderError {
                        V6ExportFailureCard(message: renderError, retry: render)
                    } else if let img = previewImage {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: .infinity)
                            .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius))
                            .overlay(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius).stroke(Ky.line, lineWidth: KanyuV6.Metric.hairline))
                            .accessibilityLabel("海报预览图".scriptConverted)
                            .accessibilityIgnoresInvertColors(true)
                            .kyZoomablePreview(image: img)
                    } else {
                        ProgressView("正在渲染海报…".scriptConverted).tint(Ky.qingdai)
                            .frame(maxWidth: .infinity)
                    }

                    if fileURL != nil, let img = previewImage {
                        ShareLink(item: Image(uiImage: img), preview: SharePreview("编辑后海报".scriptConverted, image: Image(uiImage: img))) {
                            Label("保存 / 分享编辑后海报（1080宽 PNG）".scriptConverted, systemImage: "square.and.arrow.up")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, KanyuV6.Metric.shareButtonPaddingV)
                        }
                        .buttonStyle(KyPrimaryButton())
                        Button {
                            let savingKey = renderKey
                            PosterPhotoSaver.save(img) { message in
                                if renderKey == savingKey { saveMessage = message }
                            }
                        } label: {
                            Label("保存到相册".scriptConverted, systemImage: "photo.badge.plus")
                                .font(.headline)
                                .frame(maxWidth: .infinity, minHeight: KanyuV6.Metric.minimumHitTarget)
                        }
                        .buttonStyle(.bordered)
                        .tint(Ky.qingdai)
                        if let saveMessage {
                            Text(saveMessage.scriptConverted)
                                .font(KanyuV6.Typography.shareFeedback).foregroundStyle(Ky.sub).multilineTextAlignment(.center)
                                .lineSpacing(KanyuV6.Typography.noteLineSpacing).fixedSize(horizontal: false, vertical: true)
                        }
                        Text("分享单点「存储图像」可存入相册，或点「保存到相册」直接存入；也可以直接转发微信。".scriptConverted)
                            .font(KanyuV6.Typography.shareFeedback).foregroundStyle(Ky.sub).multilineTextAlignment(.center)
                            .lineSpacing(KanyuV6.Typography.noteLineSpacing).fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(KanyuV6.Metric.pageInset)
            }
            .background(Ky.bg)
            .navigationTitle("海报编辑器".scriptConverted)
        .scrollDismissesKeyboard(.interactively)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Ky.bg, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭".scriptConverted) { dismiss() }
                }
            }
            .task(id: renderKey) { render() }
            // 标题/副标改了未应用时禁下滑关闭，防误滑丢稿；关闭按钮不受影响
            .interactiveDismissDisabled(titleDraft != appliedTitle || subtitleDraft != appliedSubtitle)
        }
    }

    private func refreshRenderKey() {
        renderKey = "\(style.rawValue)-\(accent.rawValue)-\(appliedTitle)-\(appliedSubtitle)"
    }

    // 与 PosterSheetView.render 同款渲染路径（ImageRenderer 在主线程渲染，完成后展示缓存图）
    @MainActor private func render() {
        let chart = chart, name = name, style = style, accent = accent
        let title = appliedTitle, subtitle = appliedSubtitle, expectedKey = renderKey
        let request = UUID()
        renderRequestID = request
        fileURL = nil; previewImage = nil; renderError = nil; saveMessage = nil
        Task { @MainActor in
            guard self.renderRequestID == request else { return }
            let view = PosterView(chart: chart, name: name, style: style,
                titleOverride: title.isEmpty ? nil : title,
                subtitleOverride: subtitle.isEmpty ? nil : subtitle,
                accentOverride: style == .xuanye ? nil : accent.color)
            let scheme: ColorScheme = style == .xuanye ? .dark : .light
            let output: PosterRasterizer.Output
            do {
                output = try PosterRasterizer.render(view.environment(\.colorScheme, scheme).environment(\.dynamicTypeSize, .large))
            } catch {
                renderError = error.localizedDescription; KyV6.failure(renderError?.scriptConverted)
                return
            }
            let img = output.image, data = output.pngData
            let fileName = "poster-\(ReportBuilder.exportName(name.isEmpty ? "chart" : name))\(style.fileSuffix).png"
            do {
                let url = try ReportExportArchive.save(data, fileName: fileName)
                guard self.renderRequestID == request, self.renderKey == expectedKey else { return }
                previewImage = img; fileURL = url
            } catch {
                renderError = "海报写入失败，请检查剩余空间后重试。".scriptConverted; KyV6.failure(renderError?.scriptConverted)
            }
        }
    }
}
