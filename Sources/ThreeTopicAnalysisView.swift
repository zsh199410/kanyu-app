import SwiftUI

/// Presents only the frozen workbench snapshot and explicitly sourced dual-system signals.
@MainActor
struct ThreeTopicAnalysisView: View {
    let snapshot: ThreeScopeEvidence.Snapshot
    @EnvironmentObject private var peopleStore: PeopleStore
    @State private var topic = ThreeTopicAnalysis.Topic.overview
    @State private var palace = 0
    @State private var cross: LocalAIFactSnapshot?

    private var valid: Bool {
        peopleStore.currentPerson == snapshot.person && LocalFactRules.current == snapshot.rules
    }

    private func rows(_ facts: [LocalAIFact]) -> [ThreeTopicAnalysis.Fact] {
        facts.map { .init(id: $0.id, title: $0.title, value: $0.value) }
    }

    private var sections: [ThreeTopicAnalysis.Section]? {
        guard valid else { return nil }
        func group(_ id: String) -> ThreeScopeEvidence.Group? {
            snapshot.groups.first { $0.id == id }
        }
        guard let b = group("bazi"), let z = group("ziwei"), let q = group("qimen") else { return nil }
        return ThreeTopicAnalysis.organize(topic: topic, bazi: rows(b.facts), ziwei: rows(z.facts),
            qimen: rows(q.facts), cross: rows(cross?.facts ?? []),
            palace: palace == 0 ? nil : palace,
            receipts: ["bazi": b.receipt, "ziwei": z.receipt, "qimen": q.receipt, "cross": cross?.rule ?? "尚无双术资料"])
    }

    private func report(_ sections: [ThreeTopicAnalysis.Section]) -> String {
        let intro = ["三术主题资料分析 · " + topic.rawValue, "命主：" + snapshot.person.name,
                     "事项起局：" + DisplayTimeReceipt.beijing(snapshot.event),
                     "奇门选宫：" + (palace == 0 ? "未指定" : "\(palace)宫（人工选择）"),
                     "本命与事项盘分层显示，既有双术信号不等同三术裁决，不提供事件概率。"]
        let audit = ThreeScopeAudit.inspect(topic: topic, palace: palace == 0 ? nil : palace, sections: sections)
        var lines = intro
        lines.append("")
        lines.append("【三术证据核查】")
        for row in audit {
            lines.append(row.title + "：" + row.detail)
        }
        lines.append("")
        lines.append("各术证据分开呈现，不投票、不加权、不出综合分；缺失明示，不补位编造。")
        for section in sections {
            lines.append(section.title + (section.facts.isEmpty
                ? "：本主题无对应证据（缺失）"
                : "：本主题有 \(section.facts.count) 条原生证据"))
        }
        for section in sections {
            lines.append("")
            lines.append(section.title)
            lines.append(section.receipt)
            if section.facts.isEmpty { lines.append("本主题暂无对应来源条目。") }
            for fact in section.facts { lines.append(fact.title + "：" + fact.value) }
        }
        return lines.joined(separator: "\n")
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 14) {
                Text("三术主题分析").font(KanyuV6.Typography.pageTitle).accessibilityAddTraits(.isHeader)
                Text("按主题整理原生事实；奇门宫位由用户明确选择，不自动假定用神。")
                    .font(.footnote).foregroundStyle(Ky.sub)
                if !valid {
                    Text("命主或排盘口径已改变，请返回工作台重新生成资料。")
                        .foregroundStyle(Ky.cinnabar).kyCard()
                } else {
                    VStack(alignment: .leading, spacing: 10) {
                        Picker("主题", selection: $topic) {
                            ForEach(ThreeTopicAnalysis.Topic.allCases) { t in
                                Text(t.rawValue).tag(t)
                            }
                        }.accessibilityLabel("分析主题").accessibilityValue(topic.rawValue)
                            .accessibilityIdentifier("threeTopic.topic")
                        Picker("奇门指定宫位", selection: $palace) {
                            Text("不指定").tag(0)
                            ForEach(1...9, id: \.self) { p in Text("\(p)宫").tag(p) }
                        }.accessibilityLabel("奇门指定宫位")
                            .accessibilityValue(palace == 0 ? "不指定" : "\(palace)宫")
                            .accessibilityHint("宫位由你明确选择，不自动假定用神")
                            .accessibilityIdentifier("threeTopic.palace")
                        Text("事项时间：" + DisplayTimeReceipt.beijing(snapshot.event))
                            .font(.caption).foregroundStyle(Ky.sub)
                    }.kyCard()
                    if let sections {
                        let facts = ThreeTopicAnalysis.balanced(sections).map {
                            LocalAIFact(id: $0.id, title: $0.title, value: $0.value)
                        }
                        ThreeScopeAuditPanel(rows: ThreeScopeAudit.inspect(topic: topic,
                            palace: palace == 0 ? nil : palace, sections: sections))
                        VStack(alignment: .leading, spacing: 8) {
                Text("一致与分歧").font(.headline).accessibilityAddTraits(.isHeader)
                Text("各术证据分开呈现：同向只说明证据并列，分歧不投票、不加权、不出综合分，裁决留人。缺哪术证据明示缺失，不补位编造。")
                    .font(.footnote).foregroundStyle(Ky.sub)
                ForEach(sections) { section in
                    Text(section.title + (section.facts.isEmpty
                        ? "：本主题无对应证据（缺失）"
                        : "：本主题有 \(section.facts.count) 条原生证据"))
                        .font(.footnote)
                }
            }.kyCard()
            ForEach(sections) { section in
                            VStack(alignment: .leading, spacing: 8) {
                                Text(section.title).font(.headline)
                                if section.facts.isEmpty {
                                    Text("本主题暂无对应来源条目。").font(.footnote).foregroundStyle(Ky.sub)
                                }
                                ForEach(section.facts) { fact in
                                    Text(fact.title).font(.subheadline.weight(.semibold))
                                    Text(fact.value).font(.footnote).textSelection(.enabled)
                                }
                                DisclosureGroup("原生计算口径") {
                                    Text(section.receipt).font(.caption).foregroundStyle(Ky.sub)
                                }
                            }.kyCard()
                        }
                        AutoModuleAIPanel(title: "三术主题 · " + topic.rawValue, facts: facts,
                            rule: "跨来源轮询取证 · 不推断新裁决",
                            reportEvidence: report(sections), reportOwnerID: snapshot.person.id)
                        NavigationLink {
                            ProfessionalNarrativeView(title: "三术主题 · " + topic.rawValue,
                                person: snapshot.person, rules: snapshot.rules,
                                receipt: report(sections), facts: facts)
                        } label: { Label("试用本地 AI 生成式解读", systemImage: "text.bubble") }
                            .buttonStyle(.bordered)
                        NavigationLink {
                            ProfessionalClassicsFusionView(title: "三术主题 · " + topic.rawValue,
                                person: snapshot.person, rules: snapshot.rules,
                                receipt: report(sections), facts: facts)
                        } label: { Label("三术 × 古籍依据研读", systemImage: "books.vertical") }
                            .buttonStyle(.bordered)
                        NavigationLink {
                            LocalEvidenceReportView(title: "三术主题资料报告", report: report(sections), ownerID: snapshot.person.id)
                        } label: { Label("查看并导出主题报告", systemImage: "doc.text") }
                            .buttonStyle(KyPrimaryButton())
                    } else {
                        Text("资料校验未通过，请重新排盘。").foregroundStyle(Ky.cinnabar)
                    }
                }
            }.padding(16).padding(.bottom, 60)
        }
        .background(Ky.bg)
        .navigationTitle("主题分析").navigationBarTitleDisplayMode(.inline)
        .task {
            guard valid, !Task.isCancelled else { return }
            var input = LocalFactInput()
            input.scope = .cross
            if let value = LocalMultiFactSource.snapshot(snapshot.person, input: input),
               value.ownerID == snapshot.person.id, valid, !Task.isCancelled {
                cross = value
            }
        }
    }
}
