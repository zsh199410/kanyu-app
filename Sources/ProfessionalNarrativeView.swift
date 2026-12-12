import SwiftUI
import KanyuQwenKit

@MainActor
struct ProfessionalNarrativeView: View {
    let title: String
    let person: Person
    let rules: LocalFactRules
    let receipt: String
    let facts: [LocalAIFact]
    @EnvironmentObject private var peopleStore: PeopleStore
    @Environment(\.scenePhase) private var phase
    @ObservedObject private var controller = LocalAskController.shared
    @ObservedObject private var qwen = QwenModelState.shared
    @State private var confirm = false
    @State private var task: Task<Void, Never>?
    @State private var generation: UUID?
    @State private var draft: ProfessionalNarrativeContract.Draft?
    @State private var used: [LocalAIFact] = []
    @State private var message = ""

    private var valid: Bool {
        peopleStore.currentPerson == person && LocalFactRules.current == rules &&
        controller.enabled && phase == .active
    }
    private var canStart: Bool { valid && qwen.available && !controller.busy && task == nil }
    private var report: String {
        var lines = [title, "AI 生成式研读草稿（未经语义核验）",
                     draft?.text ?? "", "引用 ID 合法不代表内容正确或传统预测有效。",
                     "", "【引用的原生资料】"]
        for fact in used { lines.append(fact.id + " · " + fact.title + "：" + fact.value) }
        lines.append(""); lines.append("【完整原始资料与计算收据】"); lines.append(receipt)
        return lines.joined(separator: "\n")
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                Text("本地生成式研读 · 试点").font(KanyuV6.Typography.pageTitle)
                Text("由已安装的 Qwen 在设备端生成短篇草稿。程序只核查 JSON 结构、长度与引用是否存在，不证明草稿符合原文。请逐条核对；原生盘面不变。")
                    .font(.footnote).foregroundStyle(Ky.sub)
                if !controller.enabled {
                    Toggle("启用端侧 AI", isOn: $controller.enabled)
                }
                if !qwen.available {
                    Text("未安装可用本地模型，或当前设备不支持。请在本地 AI 控制中心主动管理模型；此页不会自动下载。")
                        .font(.caption).foregroundStyle(Ky.sub)
                }
                Button("生成一次研读草稿") { confirm = true }
                    .buttonStyle(KyPrimaryButton()).disabled(!canStart)
                if task != nil {
                    ProgressView("本机生成中")
                    Button("取消本次生成") { invalidate() }.buttonStyle(.bordered)
                }
                if !message.isEmpty { Text(message).font(.caption).foregroundStyle(Ky.sub) }
                if valid, let draft, !draft.text.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("AI 草稿 · 未核验").font(.headline)
                        Text(draft.text).textSelection(.enabled)
                    }.kyCard()
                    Text("逐条核对引用依据").font(.headline)
                    ForEach(used) { fact in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(fact.id + " · " + fact.title).font(.subheadline.weight(.semibold))
                            Text(fact.value).font(.footnote).textSelection(.enabled)
                        }.kyCard()
                    }
                    ShareLink(item: report) { Label("分享含原始依据的草稿", systemImage: "square.and.arrow.up") }
                        .buttonStyle(.bordered)
                }
            }.padding(16)
        }.background(Ky.bg).navigationTitle("生成式研读")
            .confirmationDialog("使用本机模型生成一次未核验研读草稿？", isPresented: $confirm) {
                Button("确认本机生成") { start() }
                Button("取消", role: .cancel) {}
            }
            .task { await qwen.refresh() }
            .onChange(of: valid) { _, value in if !value { invalidate() } }
            .onDisappear { invalidate() }
    }

    private func invalidate() {
        generation = nil; task?.cancel(); task = nil
        draft = nil; used = []; message = ""
    }

    private func start() {
        guard canStart else { return }
        draft = nil; used = []; message = ""
        let id = UUID(); generation = id
        task = Task { @MainActor in
            defer { if generation == id { task = nil; generation = nil } }
            do {
                let input = try ProfessionalNarrativeContract.prepare(topic: title, facts: facts)
                try await AutomaticLocalAIQueue.shared.acquire()
                defer { AutomaticLocalAIQueue.shared.release() }
                guard generation == id, valid, !controller.busy, qwen.available, !Task.isCancelled else { return }
                let raw = try await QwenEngine.shared.explain(prompt: input.prompt)
                guard generation == id, valid, !controller.busy, !Task.isCancelled else { return }
                guard let value = ProfessionalNarrativeContract.validate(raw, facts: input.facts) else {
                    message = "模型输出未通过格式或引用检查，已丢弃。原始资料仍可正常阅读。"; return
                }
                guard !value.text.isEmpty else { message = "本次没有生成可展示草稿。"; return }
                used = value.evidenceIDs.compactMap { id in input.facts.first { $0.id == id } }
                draft = value
            } catch {
                if generation == id, !Task.isCancelled {
                    message = "本次本地生成未完成。请检查模型状态，原始资料不受影响。"
                }
            }
        }
    }
}
