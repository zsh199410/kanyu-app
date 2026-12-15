import SwiftUI

@MainActor
struct ProfessionalClassicsFusionView: View {
    let title: String
    let person: Person
    let rules: LocalFactRules
    let receipt: String
    let facts: [LocalAIFact]
    @EnvironmentObject private var peopleStore: PeopleStore
    @State private var query = ""
    @State private var bundle: ProfessionalClassicsFusion.Bundle?
    @State private var error = ""

    private var valid: Bool {
        peopleStore.currentPerson == person && LocalFactRules.current == rules
    }

    private func search() {
        let span = KyPerf.begin(.classicsFusion)
        defer { span.end(count: bundle?.citations.count) }
        bundle = nil; error = ""
        guard valid else { error = "命主或计算口径已改变，请返回重建资料。"; return }
        bundle = ProfessionalClassicsFusion.prepare(query: query, facts: facts,
            corpus: LocalClassicsResearchView.corpus)
        if bundle == nil { error = "检索词或来源资料不符合检索契约。" }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                Text("三术 × 古籍依据研读").font(KanyuV6.Typography.pageTitle).accessibilityAddTraits(.isHeader)
                Text(title).font(.headline)
                Text("仅检索已有原文；盘面事实与古籍分开陈列。AI 只能筛选依据，不建立自动吉凶裁决。")
                    .font(.footnote).foregroundStyle(Ky.sub)
                if !valid {
                    Text("命主或计算口径已改变，请返回重建资料。").foregroundStyle(Ky.cinnabar)
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        TextField("检索词，例如月令、用神、四化", text: $query)
                            .textFieldStyle(.roundedBorder).submitLabel(.search).onSubmit { search() }
                            .accessibilityLabel("古籍检索词").accessibilityHint("输入月令、用神、四化等词，在本机古籍库检索")
                            .accessibilityIdentifier("classicsFusion.query")
                        Button("检索本地古籍并关联本次资料") { search() }
                            .buttonStyle(KyPrimaryButton())
                            .accessibilityHint("只检索本机已收录原文，不生成古籍")
                            .accessibilityIdentifier("classicsFusion.search")
                        Text("本机库 " + ClassicsData.version + " · 最多8条盘面要点与8条古籍候选。")
                            .font(.caption).foregroundStyle(Ky.sub)
                    }.kyCard()
                    if !error.isEmpty { Text(error).foregroundStyle(Ky.cinnabar) }
                    if let bundle {
                        let report = bundle.report(title: title, receipt: receipt, corpusVersion: ClassicsData.version)
                        Text("原生盘面 · \(bundle.chartFacts.count)条").font(.headline).accessibilityAddTraits(.isHeader)
                        ForEach(bundle.chartFacts) { fact in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(fact.title).font(.subheadline.weight(.semibold))
                                Text(fact.value).font(.footnote).textSelection(.enabled)
                            }.kyCard().accessibilityElement(children: .combine)
                        }
                        Text("古籍 · \(bundle.citations.count)条").font(.headline).accessibilityAddTraits(.isHeader)
                        if bundle.citations.isEmpty {
                            Text("本地库未命中。不会用 AI 补写古籍。").font(.footnote).foregroundStyle(Ky.sub)
                        } else {
                            ForEach(bundle.citations) { entry in
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(entry.book + " · " + entry.chapter).font(.headline)
                                    Text(entry.source + " · 第\(entry.lineNumber)句").font(.caption).foregroundStyle(Ky.sub)
                                    Text(entry.original).textSelection(.enabled)
                                    DisclosureGroup("既有白话、校勘及出处") {
                                        Text(entry.paraphrase).font(.footnote)
                                        Text(entry.note.isEmpty ? "本库未记录异文" : entry.note).font(.caption)
                                        Text(entry.sourceURL).font(.caption2).textSelection(.enabled)
                                    }
                                }.kyCard()
                            }
                            AutoModuleAIPanel(title: "双来源研读 · " + bundle.query, facts: bundle.modelFacts,
                                rule: "盘面和古籍来源独立，相关性不等于规则适用；仅筛选原文",
                                reportEvidence: report, reportOwnerID: person.id)
                            NavigationLink {
                                ProfessionalNarrativeView(title: "双来源研读 · " + bundle.query,
                                    person: person, rules: rules, receipt: report, facts: bundle.modelFacts)
                            } label: { Label("试用本地 AI 生成式研读", systemImage: "text.bubble") }
                                .buttonStyle(.bordered)
                            NavigationLink {
                                ProfessionalDeepAnalysisView(title: "双来源研读 · " + bundle.query,
                                    receipt: "古籍相关性不代表盘面规则适用。完整盘面及出处见联合研读报告。",
                                    facts: bundle.modelFacts, ownerID: person.id)
                            } label: { Label("本地 AI 分主题取证", systemImage: "brain") }
                                .buttonStyle(.bordered)
                        }
                        NavigationLink {
                            LocalEvidenceReportView(title: "三术古籍联合研读", report: report, ownerID: person.id)
                        } label: { Label("导出完整双来源报告", systemImage: "doc.text") }
                            .buttonStyle(KyPrimaryButton())
                    }
                }
            }.padding(16)
        }.background(Ky.bg).navigationTitle("古籍联合研读")
            .onChange(of: query) { _, _ in bundle = nil; error = "" }
            .onChange(of: peopleStore.currentPerson) { _, _ in bundle = nil; error = "" }
    }
}
