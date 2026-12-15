import SwiftUI

/// Local model selects original evidence IDs for separate interpretive questions.
/// The app assembles a structured report from original sources; no generated factual claims.
@MainActor
struct ProfessionalDeepAnalysisView: View {
    let title: String
    let receipt: String
    let facts: [LocalAIFact]
    let ownerID: UUID?
    @Environment(\.scenePhase) private var phase
    @ObservedObject private var controller = LocalAskController.shared
    @ObservedObject private var qwen = QwenModelState.shared
    @AppStorage("kanyu.localai.autoTopic") private var automatic = true
    @State private var attempt = UUID()
    @State private var output: [Section] = []
    @State private var completed: Request?
    @State private var running = false

    private struct Request: Equatable {
        let attempt: UUID
        let ownerID: UUID?
        let title: String
        let receipt: String
        let facts: [LocalAIFact]
        let allowed: Bool
        let busy: Bool
        let active: Bool
    }
    private struct Section: Identifiable {
        let id: String
        let source: String
        let facts: [LocalAIFact]
    }
    private var request: Request {
        .init(attempt: attempt, ownerID: ownerID, title: title, receipt: receipt, facts: facts,
              allowed: controller.enabled && automatic, busy: controller.busy || qwen.working, active: phase == .active)
    }
    private var report: String {
        var lines = [title + " · 本地 AI 分主题解读", receipt, "模型仅选择原生依据 ID，以下文字由原资料组装；不构成独立预测或诊断。"]
        for section in output {
            lines.append(section.id + " · " + section.source)
            for fact in section.facts { lines.append(fact.title + "：" + fact.value) }
            if section.facts.isEmpty { lines.append("无可核验入选依据，不补造结论。") }
        }
        return lines.joined(separator: "\n")
    }

    var body: some View {
        let current = request
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                Text("本地 AI 深度解读").font(KanyuV6.Typography.pageTitle).accessibilityAddTraits(.isHeader)
                Text("三轮独立取证：结构要点、规则及关联、限制与分歧。模型只选原始依据，应用按主题组织；不自由生成断语。").font(.footnote).foregroundStyle(Ky.sub)
                if !controller.enabled { Toggle("启用端侧 AI", isOn: $controller.enabled) }
                else if !automatic { Toggle("启用自动筛选", isOn: $automatic) }
                if current.busy { Text("本机模型或手动问答忙碌。").font(.caption) }
                if running { ProgressView("分主题取证中").accessibilityLabel("分主题取证中").accessibilityIdentifier("deepAnalysis.progress") }
                if completed == current {
                    ForEach(output) { section in
                        VStack(alignment: .leading, spacing: 7) {
                            Text(section.id).font(.headline).accessibilityAddTraits(.isHeader)
                            Label(section.source, systemImage: "doc.text.magnifyingglass")
                                .font(.caption).foregroundStyle(Ky.sub)
                            Text("本轮引用 \(section.facts.count) 条原始依据")
                                .font(.caption2).foregroundStyle(Ky.sub)
                            if section.facts.isEmpty { Text("暂无可核验依据。").font(.caption) }
                            ForEach(section.facts) { fact in
                                Text(fact.title).font(.subheadline.weight(.semibold))
                                Text(fact.value).font(.footnote).textSelection(.enabled)
                            }
                        }.kyCard()
                    }
                    NavigationLink {
                        LocalEvidenceReportView(title: title + " · 深度解读资料", report: report, ownerID: ownerID)
                    } label: { Label("导出分主题解读资料", systemImage: "doc.text") }.buttonStyle(KyPrimaryButton())
                }
                Button("重新进行三轮取证") { attempt = UUID() }
                    .buttonStyle(.bordered).disabled(running || !current.allowed || current.busy)
                    .accessibilityHint("模型只选原始依据，不自由生成断语")
                    .accessibilityIdentifier("deepAnalysis.rerun")
            }.padding(16)
        }.background(Ky.bg).navigationTitle("AI 深度解读")
            .task(id: current) { await run(current) }
    }

    private func run(_ current: Request) async {
        guard !Task.isCancelled, current == request else { return }
        output = []; completed = nil; running = false
        guard current.allowed, current.active, !current.busy, !current.facts.isEmpty,
              Set(current.facts.map(\.id)).count == current.facts.count else { return }
        running = true
        defer { if !Task.isCancelled && current == request { running = false } }
        do { try await AutomaticLocalAIQueue.shared.acquire() } catch { return }
        defer { AutomaticLocalAIQueue.shared.release() }
        guard !Task.isCancelled, current == request else { return }
        await qwen.refresh()
        let topics = ["结构要点", "规则及关联", "限制与分歧"]
        var sections: [Section] = []
        for topic in topics {
            guard !Task.isCancelled, current == request else { return }
            let question = current.title + " · " + topic + "：仅选取直接支持该主题的原始事实；没有依据返回空数组。"
            let bounded = AutomaticLocalAIQueue.bounded(question: question, facts: current.facts)
            var selection: Section?
            if !bounded.isEmpty {
                for provider in [QwenLocalProvider() as any LocalAIProvider, AppleLocalAIProvider() as any LocalAIProvider] {
                    guard !Task.isCancelled, current == request else { return }
                    if !provider.isAvailable { continue }
                    do {
                        let raw = try await AutomaticLocalAIQueue.shared.select(provider: provider, question: question, facts: bounded)
                        guard !Task.isCancelled, current == request else { return }
                        if let selected = LocalAISelection.validate(raw, facts: bounded) {
                            selection = Section(id: topic, source: provider.displayName + " · 原文不改", facts: selected)
                            break
                        }
                    } catch { if Task.isCancelled { return } }
                }
            }
            sections.append(selection ?? Section(id: topic, source: "无可用端侧结果", facts: []))
        }
        guard !Task.isCancelled, current == request else { return }
        output = sections; completed = current
    }
}
