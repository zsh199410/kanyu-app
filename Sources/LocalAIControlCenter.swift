import SwiftUI

@MainActor
struct LocalAIControlCenter: View {
    @ObservedObject private var controller = LocalAskController.shared
    @ObservedObject private var qwen = QwenModelState.shared
    @AppStorage("kanyu.localai.autoTopic") private var automatic = true
    @Environment(\.scenePhase) private var phase
    @State private var notice = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceM) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("端侧智能管理".scriptConverted).font(KanyuV6.Typography.pageTitle).accessibilityAddTraits(.isHeader)
                    Toggle("启用端侧 AI".scriptConverted, isOn: $controller.enabled).tint(Ky.qingdai)
                        .sensoryFeedback(.selection, trigger: controller.enabled)
                        .accessibilityHint("关闭后原生排盘与解读仍可使用".scriptConverted)
                        .accessibilityIdentifier("localai.enabled")
                    Toggle("各模块自动提取要点".scriptConverted, isOn: $automatic).tint(Ky.qingdai)
                        .sensoryFeedback(.selection, trigger: automatic)
                        .disabled(!controller.enabled)
                        .accessibilityHint((controller.enabled ? "各模块自动在本机提取要点" : "先启用端侧 AI").scriptConverted)
                    Text("自动模式使用 Qwen 优先、Apple Intelligence 备选；关闭后原生排盘与解读仍可使用。".scriptConverted)
                        .font(.footnote).foregroundStyle(Ky.sub)
                    LabeledContent("Qwen 本地模型".scriptConverted, value: qwen.summaryText.scriptConverted)
                    LabeledContent("Apple Intelligence", value: (AppleLocalAIProvider().isAvailable ? "可用" : "不可用").scriptConverted)
                    LabeledContent("自动提取要点".scriptConverted, value: (!controller.enabled ? "随端侧 AI 关闭"
                        : automatic ? "开（Qwen 优先、Apple 备选）" : "关").scriptConverted)
                    LabeledContent("手动本地问答".scriptConverted, value: (!controller.enabled ? "随端侧 AI 关闭"
                        : qwen.available || AppleLocalAIProvider().isAvailable ? "可用" : "无可用模型").scriptConverted)
                    LabeledContent("当前推理".scriptConverted, value: (qwen.inferring || controller.busy ? "推理中" : "空闲").scriptConverted)
                    LabeledContent("推理队列".scriptConverted, value: qwen.queueStatusText.scriptConverted)
                    LabeledContent("模型已占空间".scriptConverted, value: (qwen.occupiedBytes.map(QwenModelState.byteText) ?? "统计中").scriptConverted)
                    LabeledContent("温度状态".scriptConverted, value: QwenModelState.thermalShortText.scriptConverted)
                    Text("自动模式整理原生依据；生成式研读需在对应三术或古籍页面主动确认。".scriptConverted)
                        .font(.caption).foregroundStyle(Ky.sub)
                }.kyCard()
                VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceS) {
                    KanyuV6SectionHeader(title: "工作入口")
                    NavigationLink { AskView() } label: {
                        ProfessionalNavigationCard(title: "手动本地问答", subtitle: "选择本次问题与原生事实", symbol: "bubble.left.and.bubble.right")
                    }.buttonStyle(.plain).accessibilityIdentifier("localai.ask")
                    NavigationLink { LocalClassicsResearchView() } label: {
                        ProfessionalNavigationCard(title: "离线古籍智库", subtitle: "原文与出处检索", symbol: "books.vertical")
                    }.buttonStyle(.plain).accessibilityIdentifier("localai.classics")
                    NavigationLink { EvidenceReportArchiveView() } label: {
                        ProfessionalNavigationCard(title: "资料报告归档", subtitle: "浏览主动保存的资料", symbol: "doc.text")
                    }.buttonStyle(.plain).accessibilityIdentifier("localai.archive")
                    NavigationLink { ProfessionalWorkbenchView() } label: {
                        ProfessionalNavigationCard(title: "五大专业工作台", subtitle: "原生专业工具与 AI 取证", symbol: "square.grid.2x2")
                    }.buttonStyle(.plain).accessibilityIdentifier("localai.workbench")
                }.kyCard()
                QwenModelPanel(model: qwen, inferenceBusy: controller.busy).kyCard()
                VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceS) {
                    KanyuV6SectionHeader(title: "性能与隐私")
                    Text("自动推理串行；32条事实 / 8000字节输入预算；最多16项结果在内存复用120秒；模型空闲45秒释放。实际性能以真机为准。".scriptConverted)
                        .font(.footnote).foregroundStyle(Ky.sub)
                    Button("清除自动 AI 内存结果缓存".scriptConverted) {
                        AutomaticLocalAIQueue.shared.clearCache()
                        notice = "已清除内存结果缓存；不删除模型文件或手动历史。"
                    }.buttonStyle(KanyuV6SecondaryButton()).accessibilityHint("只清内存缓存，不删除模型文件或手动历史".scriptConverted)
                    NavigationLink { KyPerfPanelView() } label: {
                        ProfessionalNavigationCard(title: "性能记录", subtitle: "启动、排盘、检索、长图最近耗时（只读）", symbol: "gauge.with.dots.needle.33percent")
                    }.buttonStyle(.plain).accessibilityIdentifier("localai.perf")
                    if !notice.isEmpty { Text(notice.scriptConverted).font(.caption).foregroundStyle(Ky.sub) }
                    Text("不会自动下载权重、上传命盘或写入自动问答历史。".scriptConverted)
                        .font(.caption).foregroundStyle(Ky.sub)
                    Text("大白话：排盘、古籍检索、AI 解读都在本机完成，不出网；只有你手动点下载模型时才联网。Qwen 模型为开源权重（Apache-2.0 许可证），下载后存本机，可随时删除释放空间；Apple Intelligence 为系统端侧能力，不可用时明示不可用，不假装可用、不静默转云端。".scriptConverted)
                        .font(.caption).foregroundStyle(Ky.sub)
                }.kyCard()
            }.padding(KanyuV6.Metric.pageInset).padding(.bottom, 60)
        }
        .background(Ky.bg)
        .navigationTitle("本地 AI 控制中心".scriptConverted).navigationBarTitleDisplayMode(.inline)
        .task { await qwen.refresh() }
        .onChange(of: controller.enabled) { _, enabled in
            if !enabled { AutomaticLocalAIQueue.shared.clearCache() }
        }
        .onChange(of: automatic) { _, enabled in
            if !enabled { AutomaticLocalAIQueue.shared.clearCache() }
        }
        .onChange(of: phase) { _, value in
            if value != .active { AutomaticLocalAIQueue.shared.clearCache() }
        }
        // 模型下载/推理防自动锁屏，结束或离页即恢复
        .onChange(of: controller.busy || qwen.working || qwen.inferring) { _, active in UIApplication.shared.isIdleTimerDisabled = active }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }
}
