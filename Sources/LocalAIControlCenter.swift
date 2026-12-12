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
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("端侧智能管理").font(KanyuV6.Typography.pageTitle)
                    Toggle("启用端侧 AI", isOn: $controller.enabled)
                    Toggle("各模块自动提取要点", isOn: $automatic)
                        .disabled(!controller.enabled)
                    Text("自动模式使用 Qwen 优先、Apple Intelligence 备选；关闭后原生排盘与解读仍可使用。")
                        .font(.footnote).foregroundStyle(Ky.sub)
                    LabeledContent("Apple Intelligence", value: AppleLocalAIProvider().isAvailable ? "可用" : "不可用")
                    LabeledContent("Qwen", value: qwen.available ? "可用" : "未就绪")
                    NavigationLink("手动本地问答") { AskView() }.buttonStyle(.bordered)
                    NavigationLink("离线古籍智库") { LocalClassicsResearchView() }.buttonStyle(.bordered)
                    NavigationLink("资料报告归档") { EvidenceReportArchiveView() }.buttonStyle(.bordered)
                    NavigationLink("五大专业工作台") { ProfessionalWorkbenchView() }.buttonStyle(.bordered)
                }.kyCard()
                QwenModelPanel(model: qwen, inferenceBusy: controller.busy).kyCard()
                VStack(alignment: .leading, spacing: 8) {
                    Text("性能与隐私").font(.headline)
                    Text("自动推理串行；32条事实 / 8000字节输入预算；最多16项结果在内存复用120秒；模型空闲45秒释放。实际性能以真机为准。")
                        .font(.footnote).foregroundStyle(Ky.sub)
                    Button("清除自动 AI 内存结果缓存") {
                        AutomaticLocalAIQueue.shared.clearCache()
                        notice = "已清除内存结果缓存；不删除模型文件或手动历史。"
                    }.buttonStyle(.bordered)
                    if !notice.isEmpty { Text(notice).font(.caption).foregroundStyle(Ky.sub) }
                    Text("不会自动下载权重、上传命盘或写入自动问答历史。")
                        .font(.caption).foregroundStyle(Ky.sub)
                }.kyCard()
            }.padding(16).padding(.bottom, 60)
        }
        .background(Ky.bg)
        .navigationTitle("本地 AI 控制中心").navigationBarTitleDisplayMode(.inline)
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
    }
}
