import SwiftUI

// Display-only automation. Facts are derived from the visible engine result, never a second chart.
@MainActor
struct AutoModuleAIPanel: View {
    let title: String
    let facts: [LocalAIFact]
    let rule: String
    var reportEvidence: String? = nil
    var reportOwnerID: UUID? = nil
    @Environment(\.scenePhase) private var phase
    @ObservedObject private var controller = LocalAskController.shared
    @ObservedObject private var qwen = QwenModelState.shared
    @AppStorage("kanyu.localai.autoTopic") private var automatic = true
    @State private var output: Output?
    @State private var running = false

    private struct Request: Equatable {
        let title: String
        let facts: [LocalAIFact]
        let rule: String
        let reportOwnerID: UUID?
        let reportEvidence: String?
        let active: Bool
        let allowed: Bool
        let busy: Bool
    }
    private struct Output {
        let request: Request
        let selected: [LocalAIFact]
        let source: String
    }
    private var request: Request {
        Request(title: title, facts: facts, rule: rule, reportOwnerID: reportOwnerID,
                reportEvidence: reportEvidence, active: phase == .active,
                allowed: controller.enabled && automatic, busy: controller.busy || qwen.working)
    }

    var body: some View {
        let current = request
        VStack(alignment: .leading, spacing: 8) {
            Label(title + " · 本地 AI 要点", systemImage: "cpu")
                .font(.subheadline.weight(.semibold)).foregroundStyle(Ky.qingdai)
                .accessibilityAddTraits(.isHeader)
            if !controller.enabled {
                Toggle("启用端侧 AI", isOn: $controller.enabled)
            } else if !automatic {
                Toggle("启用自动筛选", isOn: $automatic).accessibilityHint("在本机自动筛选原始资料要点")
            } else if current.busy {
                Text("手动问答或模型管理进行中。").font(.caption).foregroundStyle(Ky.sub)
            } else if let output, output.request == current {
                Text(output.source).font(.caption).foregroundStyle(Ky.sub)
                ForEach(output.selected) { fact in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(fact.title).font(.subheadline.weight(.semibold))
                        Text(fact.value).font(.footnote).textSelection(.enabled)
                    }.accessibilityElement(children: .combine)
                }
                Text(rule).font(.caption2).foregroundStyle(Ky.sub)
                if let reportEvidence, !output.selected.isEmpty {
                    NavigationLink {
                        LocalEvidenceReportView(title: title + " · AI 辅助资料报告",
                            report: reportEvidence + "\n\nAI 辅助筛选：" + output.source + "\n" +
                            output.selected.map { $0.title + "：" + $0.value }.joined(separator: "\n"), ownerID: reportOwnerID)
                    } label: {
                        Label("查看并导出 AI 辅助报告", systemImage: "doc.text")
                            .font(.subheadline.weight(.semibold))
                    }.buttonStyle(.bordered)
                }
            } else if running {
                ProgressView("本机筛选中").accessibilityLabel("本机筛选中")
            }
        }
        .kyCard()
        .task(id: current) { await run(current) }
    }

    private func run(_ current: Request) async {
        guard !Task.isCancelled, request == current else { return }
        output = nil
        running = false
        guard current.allowed, current.active, !current.busy, !current.facts.isEmpty,
              Set(current.facts.map(\.id)).count == current.facts.count, !Task.isCancelled else { return }
        running = true
        defer { if !Task.isCancelled && request == current { running = false } }
        do { try await Task.sleep(nanoseconds: 400_000_000) } catch { return }
        do { try await AutomaticLocalAIQueue.shared.acquire() } catch { return }
        defer { AutomaticLocalAIQueue.shared.release() }
        guard !Task.isCancelled, request == current else { return }
        await qwen.refresh()
        guard !Task.isCancelled, request == current else { return }
        let question = "筛选与" + current.title + "直接相关的原始资料要点；不预测、不诊断、不提供行动建议。"
        let boundedFacts = AutomaticLocalAIQueue.bounded(question: question, facts: current.facts)
        guard !boundedFacts.isEmpty else {
            output = Output(request: current, selected: [], source: "本次资料超过端侧输入预算，原生内容照常显示。")
            return
        }
        for provider in [QwenLocalProvider() as any LocalAIProvider, AppleLocalAIProvider() as any LocalAIProvider] {
            guard !Task.isCancelled, request == current else { return }
            guard provider.isAvailable else { continue }
            do {
                let raw = try await AutomaticLocalAIQueue.shared.select(provider: provider, question: question, facts: boundedFacts)
                guard !Task.isCancelled, request == current else { return }
                guard let selected = LocalAISelection.validate(raw, facts: boundedFacts) else { continue }
                output = Output(request: current, selected: selected, source: provider.displayName + " · 本机筛选 · 原文不改")
                return
            } catch {
                guard !Task.isCancelled, request == current else { return }
            }
        }
        guard !Task.isCancelled, request == current else { return }
        output = Output(request: current, selected: [], source: "无可用端侧结果，原生计算照常显示。")
    }
}

@MainActor
enum ModuleAIFacts {
    private static func f(_ id: String, _ title: String, _ value: String) -> LocalAIFact {
        LocalAIFact(id: id, title: title, value: value)
    }
    static func bazi(_ c: BaziChart) -> [LocalAIFact] {
        [f("pillars", "四柱", c.pillars.joined(separator: " · ")),
         f("master", "日主", c.rizhu),
         f("gods", "四干十神", c.stemShiShen.joined(separator: " · ")),
         f("hidden", "藏干", c.hideGan.map { $0.joined(separator: " ") }.joined(separator: " · ")),
         f("hidden_gods", "藏干十神", c.hideShiShen.map { $0.joined(separator: " ") }.joined(separator: " · ")),
         f("nayin", "纳音", c.naYin.joined(separator: " · ")),
         f("growth", "十二长生", c.diShi.joined(separator: " · ")),
         f("empty", "旬空", c.xunKong)] + decades(c)
    }
    static func group(_ charts: [BaziChart]) -> [LocalAIFact] {
        charts.enumerated().flatMap { i, c in
            let prefix = "第\(i + 1)盘 · "
            return [f("group_\(i)_pillars", prefix + "四柱", c.pillars.joined(separator: " · ")),
                    f("group_\(i)_master", prefix + "日主", c.rizhu),
                    f("group_\(i)_day", prefix + "日柱", c.dayPillar),
                    f("group_\(i)_gods", prefix + "四干十神", c.stemShiShen.joined(separator: " · "))]
        }
    }
    static func decades(_ c: BaziChart) -> [LocalAIFact] {
        c.dayunGanZhi.enumerated().map { i, gz in
            f("decade_\(i)", "大运 \(c.dayunStartYear(i))–\(c.dayunStartYear(i) + 9)", gz)
        }
    }
    static func ziwei(_ c: ZiweiChart) -> [LocalAIFact] {
        c.palaces.enumerated().map { i, p in
            let stars = (p.majors + p.minors).map { $0.star + ($0.mutagen.map { "化" + $0 } ?? "") }
            return f("palace_\(i)", p.name + "宫", p.stem + " · " + stars.joined(separator: "、"))
        } + [f("ju", "五行局", c.juName)]
    }
    static func qimen(_ c: QimenEngine.Chart) -> [LocalAIFact] {
        [f("pillars", "起局四柱", c.pillars.joined(separator: " · ")),
         f("ju", "阴阳遁及局数", (c.yang ? "阳遁" : "阴遁") + "\(c.ju)局"),
         f("zhifu", "值符", c.zhiFuStar + " · \(c.zhiFuPalace)宫"),
         f("zhishi", "值使", c.zhiShiDoor + " · \(c.zhiShiPalace)宫")] +
        c.palaces.sorted(by: { $0.key < $1.key }).map { k, p in
            f("palace_\(k)", "\(k)宫", [p.diStem, p.tianStem ?? "—", p.star ?? "—", p.door ?? "—", p.god ?? "—"].joined(separator: " · "))
        }
    }
    static func almanac(_ date: Date) -> [LocalAIFact] {
        let i = AlmanacLunarCache.dayInfo(for: date)
        return [f("date", "日期干支", i.yearInGanZhi + " · " + i.monthInGanZhi + " · " + i.dayInGanZhi),
                f("yi", "宜", i.dayYi.joined(separator: " · ")), f("ji", "忌", i.dayJi.joined(separator: " · ")),
                f("xiu", "二十八宿", i.xiuText), f("jieqi", "相邻节气", i.jieQiText)]
    }
    static func fengshui(period: Int, sit: String, face: String, chart: FengshuiEngine.Chart, annualYear: Int) -> [LocalAIFact] {
        var rows = [f("orientation", "坐向", sit + "山" + face + "向"), f("period", "元运", "\(period)运"),
                    f("annual", "流年入中星", "\(annualYear)年 · \(FengshuiEngine.annualStar(year: annualYear))")]
        for (i, palace) in FengshuiEngine.displayPalaces.enumerated() {
            if let m = chart.mtn[palace], let v = chart.face[palace], let b = chart.base[palace] {
                rows.append(f("palace_\(i)", palace + "宫", "山星 \(m) · 向星 \(v) · 运星 \(b)"))
            }
        }
        return rows
    }
    static func yunqi(_ year: Int) -> [LocalAIFact] {
        let a = YunQiFacts.annual(year: year)
        return [f("year", "年干支", a.yearGanZhi), f("yun", "岁运", a.yun + "运" + a.tai),
                f("sitian", "司天", a.sitian), f("zaiquan", "在泉", a.zaiquan)]
    }
}
