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
                Text("本地生成式研读 · 试点").font(KanyuV6.Typography.pageTitle).accessibilityAddTraits(.isHeader)
                Text("由已安装的 Qwen 在设备端生成短篇草稿。程序核查 JSON 结构、引用是否存在，并把草稿提到的干支、数字、十神、宫位、格局名与所给资料逐项对账；对不上会指出哪句哪个词。这仍不证明草稿符合原文，请逐条核对；原生盘面不变。")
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
                    .accessibilityHint(canStart ? "用本机 Qwen 生成未核验草稿，生成前会再次确认" : "需启用端侧 AI 且本地模型可用")
                    .accessibilityIdentifier("narrative.generate")
                if task != nil {
                    ProgressView("本机生成中").accessibilityLabel("本机生成中").accessibilityIdentifier("narrative.progress")
                    Button("取消本次生成") { invalidate() }.buttonStyle(.bordered)
                }
                if !message.isEmpty { Text(message).font(.caption).foregroundStyle(Ky.sub) }
                if valid, let draft, !draft.text.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("AI 草稿 · 未核验").font(.headline).accessibilityAddTraits(.isHeader)
                        Text(draft.text).textSelection(.enabled)
                    }.kyCard()
                    Text("逐条核对引用依据").font(.headline).accessibilityAddTraits(.isHeader)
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
                let prompt = input.prompt
                let raw = try await qwen.runInference { try await QwenEngine.shared.explain(prompt: prompt) }
                guard generation == id, valid, !controller.busy, !Task.isCancelled else { return }
                let value: ProfessionalNarrativeContract.Draft
                switch ProfessionalNarrativeContract.validateDetailed(raw, facts: input.facts) {
                case .valid(let draft):
                    value = draft
                case .rejected(let issues):
                    // Show which sentence mismatches which fact, not a blanket refusal.
                    // Draft is still discarded whole: deleting sentences would break
                    // the evidence correspondence the user is asked to verify.
                    let lines = issues.prefix(3).map { issue in
                        issue.term.isEmpty
                            ? "格式或引用不合规"
                            : "「\(issue.sentence)」提到的\(issue.category)「\(issue.term)」在所给资料中没有"
                    }
                    message = "本次草稿已拦截：" + lines.joined(separator: "；")
                        + (issues.count > 3 ? "；另有 \(issues.count - 3) 处" : "")
                        + "。可重新生成，原始资料仍可正常阅读。"
                    return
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
