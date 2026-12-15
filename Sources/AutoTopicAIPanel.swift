import SwiftUI

// Automatic topic reading is separate from the explicit Ask session and never writes history.
@MainActor
struct AutoTopicAIPanel: View {
    let person: Person
    let topic: V6ReadingTopic
    @Environment(\.scenePhase) private var scenePhase
    @ObservedObject private var controller = LocalAskController.shared
    @ObservedObject private var qwen = QwenModelState.shared
    @AppStorage("kanyu.localai.autoTopic") private var automatic = true
    @State private var output: Output?
    @State private var running = false

    private struct Request: Equatable {
        let person: Person
        let topic: V6ReadingTopic
        let rules: LocalFactRules
        let enabled: Bool
        let active: Bool
        let manualBusy: Bool
        let modelWorking: Bool
    }

    private struct Output {
        let request: Request
        let facts: [LocalAIFact]
        let source: String
        let rule: String
    }

    private var request: Request {
        Request(person: person, topic: topic, rules: .current,
                enabled: controller.enabled && automatic,
                active: scenePhase == .active, manualBusy: controller.busy,
                modelWorking: qwen.working)
    }

    var body: some View {
        let current = request
        VStack(alignment: .leading, spacing: 10) {
            Label("端侧 AI · 自动提取盘面要点", systemImage: "cpu")
                .font(KanyuV6.Typography.cardTitle).foregroundStyle(Ky.qingdai)
                .accessibilityAddTraits(.isHeader)
            Toggle("启用端侧 AI", isOn: $controller.enabled)
            if controller.enabled {
                Toggle("进入专题时自动筛选", isOn: $automatic).accessibilityHint("进入专题时在本机自动筛选盘面要点")
            }
            Text("已安装的 Qwen 优先，Apple Intelligence 可用时作为端侧备选。不会自动下载模型、联网推理、修改排盘或保存自动问答历史。")
                .font(.footnote).foregroundStyle(Ky.sub)
            if current.enabled && current.active {
                if current.manualBusy || current.modelWorking {
                    Text("手动问答或模型管理进行中，自动筛选暂缓。")
                        .font(.footnote).foregroundStyle(Ky.sub)
                } else if let output, output.request == current {
                    Text(output.source).font(.footnote).foregroundStyle(Ky.sub)
                    ForEach(output.facts) { fact in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(fact.title).font(.subheadline.weight(.semibold))
                            Text(fact.value).font(.body).textSelection(.enabled)
                        }
                    }
                    if !output.rule.isEmpty {
                        DisclosureGroup("盘面计算口径") {
                            Text(output.rule).font(.footnote).foregroundStyle(Ky.sub)
                        }
                    }
                } else if running {
                    ProgressView("正在本机筛选").accessibilityLabel("正在本机筛选")
                }
            }
            if topic == .wellbeing {
                Text("仅展示传统盘面结构，不推断健康状况或疾病。")
                    .font(.footnote).foregroundStyle(Ky.sub)
            }
        }
        .kyCard()
        .task(id: current) { await run(current) }
    }

    private func run(_ current: Request) async {
        guard !Task.isCancelled, request == current else { return }
        output = nil
        running = false
        guard current.enabled, current.active, !current.manualBusy, !current.modelWorking,
              !Task.isCancelled else { return }
        running = true
        defer { if !Task.isCancelled && request == current { running = false } }
        var input = LocalFactInput()
        input.scope = current.topic == .wellbeing ? .bazi : .cross
        guard let snapshot = LocalMultiFactSource.snapshot(current.person, input: input),
              snapshot.ownerID == current.person.id else {
            if !Task.isCancelled && request == current {
                output = Output(request: current, facts: [], source: "资料或口径无效，保留原生专题解读。", rule: "")
            }
            return
        }

        do { try await AutomaticLocalAIQueue.shared.acquire() } catch { return }
        defer { AutomaticLocalAIQueue.shared.release() }
        guard !Task.isCancelled, request == current else { return }
        await qwen.refresh()
        guard !Task.isCancelled, request == current else { return }
        let question = current.topic == .wellbeing
            ? "只筛选日主、十神及藏干等传统八字结构，不推断健康或疾病。"
            : "选择与" + current.topic.rawValue + "主题直接相关的八字与紫微原生盘面信号。"
        let boundedFacts = AutomaticLocalAIQueue.bounded(question: question, facts: snapshot.facts)
        guard !boundedFacts.isEmpty else {
            output = Output(request: current, facts: [], source: "本次资料超过端侧输入预算，原生解读照常显示。", rule: snapshot.rule)
            return
        }
        let providers: [any LocalAIProvider] = [QwenLocalProvider(), AppleLocalAIProvider()]
        var attempted = false
        for provider in providers {
            guard !Task.isCancelled, request == current else { return }
            guard provider.isAvailable else { continue }
            attempted = true
            do {
                let raw = try await AutomaticLocalAIQueue.shared.select(provider: provider, question: question, facts: boundedFacts)
                guard !Task.isCancelled, request == current else { return }
                guard let selected = LocalAISelection.validate(raw, facts: boundedFacts) else { continue }
                output = Output(request: current, facts: selected,
                    source: provider.displayName + (selected.isEmpty ? " · 未选出相关事实" : " · 本机筛选 · 原始盘面事实"),
                    rule: snapshot.rule)
                return
            } catch {
                guard !Task.isCancelled, request == current else { return }
            }
        }
        guard !Task.isCancelled, request == current else { return }
        output = Output(request: current, facts: [],
                        source: attempted ? "模型未完成或未通过白名单校验，保留原生专题解读。"
                                          : "没有可用端侧模型，保留原生专题解读。",
                        rule: snapshot.rule)
    }
}
