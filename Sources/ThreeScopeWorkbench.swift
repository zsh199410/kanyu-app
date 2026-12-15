import SwiftUI

// A source-separated workspace; natal charts and event charts are not interchangeable.
@MainActor
enum ThreeScopeEvidence {
    struct Group: Identifiable {
        let id: String
        let title: String
        let receipt: String
        let facts: [LocalAIFact]
    }
    struct Snapshot {
        let person: Person
        let event: Date
        let rules: LocalFactRules
        let groups: [Group]

        // Balance the prompt among the three systems. Full source rows remain available below.
        var selectedInput: [LocalAIFact] {
            let preferred = [
                ["pillars", "day_master", "ten_gods", "hidden_stems", "decades"],
                ["ming", "shen", "ju", "palace_0", "palace_1"],
                ["pillars", "ju", "jieqi", "zhifu", "zhishi"]
            ]
            return groups.enumerated().flatMap { index, group in
                preferred[index].compactMap { id in
                    group.facts.first { $0.id == id }.map {
                        LocalAIFact(id: group.id + "_" + $0.id, title: group.title + " · " + $0.title, value: $0.value)
                    }
                }
            }
        }

        var report: String {
            let intro = ["三术联合资料报告", "当前命主：" + person.name,
                         "事项起局：" + DisplayTimeReceipt.beijing(event),
                         "八字与紫微是本命资料，奇门是所选时刻的事项盘。三者不可直接视为同一时间尺度，不生成同向概率或事件保证。"]
            return (intro + groups.flatMap { group in
                ["", group.title, group.receipt] + group.facts.map { $0.title + "：" + $0.value }
            }).joined(separator: "\n")
        }
    }

    static func build(person: Person, event: Date) -> Snapshot? {
        let rules = LocalFactRules.current
        var groups: [Group] = []
        for (scope, id, title) in [(LocalFactScope.bazi, "bazi", "八字本命"),
                                    (.ziwei, "ziwei", "紫微本命"),
                                    (.qimen, "qimen", "奇门事项盘")] {
            var input = LocalFactInput()
            input.scope = scope
            input.eventTime = event
            input.qimenCorrectTime = false
            guard let snap = LocalMultiFactSource.snapshot(person, input: input),
                  snap.ownerID == person.id, !snap.facts.isEmpty else { return nil }
            groups.append(Group(id: id, title: title, receipt: snap.rule, facts: snap.facts))
        }
        guard LocalFactRules.current == rules else { return nil }
        return Snapshot(person: person, event: event, rules: rules, groups: groups)
    }
}

@MainActor
struct ThreeScopeWorkbench: View {
    @EnvironmentObject private var peopleStore: PeopleStore
    @State private var eventTime = Date()
    @State private var snapshot: ThreeScopeEvidence.Snapshot?
    @State private var error = ""
    private var current: ThreeScopeEvidence.Snapshot? {
        guard let person = peopleStore.currentPerson, let snapshot,
              snapshot.person == person, snapshot.event == eventTime,
              snapshot.rules == LocalFactRules.current else { return nil }
        return snapshot
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 14) {
                Text("本命与事项 · 三术分层取证")
                    .font(KanyuV6.Typography.pageTitle).foregroundStyle(Ky.ink)
                    .accessibilityAddTraits(.isHeader)
                Text("八字、紫微读取当前命主；奇门按下方明确选择的北京时间起局，拆补法、恒寄坤二、布暗干，不自动采用出生时间或经度。传统命理不能验证未来事件。")
                    .font(.footnote).foregroundStyle(Ky.sub)
                if let person = peopleStore.currentPerson {
                    VStack(alignment: .leading, spacing: 10) {
                        Label(person.name.isEmpty ? "未命名命主" : person.name, systemImage: "person.crop.circle")
                            .font(.headline)
                        DatePicker("事项时间（北京时间）", selection: $eventTime).accessibilityHint("奇门按此北京时间起局")
                            .environment(\.timeZone, TimeZone(secondsFromGMT: 28800)!)
                        Button("此刻") { eventTime = Date() }.buttonStyle(.bordered).accessibilityLabel("事项时间设为此刻")
                        Button("生成三术原生资料") {
                            snapshot = ThreeScopeEvidence.build(person: person, event: eventTime)
                            error = snapshot == nil ? "出生或起局参数超出支持范围，未生成不完整合参。" : ""
                        }.buttonStyle(KyPrimaryButton()).accessibilityIdentifier("threeScope.generate")
                    }.kyCard()
                } else {
                    NavigationLink("先选择人物档案") { PeopleView() }.buttonStyle(KyPrimaryButton())
                }
                NavigationLink {
                    LocalClassicsResearchView()
                } label: { Label("检索古籍依据", systemImage: "books.vertical") }
                    .buttonStyle(.bordered)
                if !error.isEmpty { Text(error).font(.footnote).foregroundStyle(Ky.cinnabar) }
                if let current {
                    AutoModuleAIPanel(title: "三术联合", facts: current.selectedInput,
                                      rule: "各术独立收据 · 原生要点筛选，不产生新裁决", reportEvidence: current.report, reportOwnerID: current.person.id)
                    NavigationLink {
                        ThreeTopicAnalysisView(snapshot: current)
                    } label: {
                        Label("三术主题分析 · 五大方向", systemImage: "list.bullet.rectangle")
                    }.buttonStyle(KyPrimaryButton())
                    ForEach(current.groups) { group in
                        VStack(alignment: .leading, spacing: 10) {
                            Text(group.title).font(.headline).foregroundStyle(Ky.ink).accessibilityAddTraits(.isHeader)
                            Text(group.receipt).font(.caption).foregroundStyle(Ky.sub)
                            DisclosureGroup("查看完整原生事实（\(group.facts.count)条）") {
                                ForEach(group.facts) { fact in
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(fact.title).font(.subheadline.weight(.semibold))
                                        Text(fact.value).font(.footnote).textSelection(.enabled)
                                    }.padding(.vertical, 3)
                                }
                            }.tint(Ky.qingdai)
                        }.kyCard()
                    }
                    NavigationLink {
                        LocalEvidenceReportView(title: "三术原生资料报告", report: current.report, ownerID: current.person.id)
                    } label: { Label("查看并导出完整原生报告", systemImage: "doc.text") }
                        .buttonStyle(KyPrimaryButton())
                }
            }.padding(16).padding(.bottom, 80)
        }
        .background(Ky.bg)
        .navigationTitle("三术联合工作台").navigationBarTitleDisplayMode(.inline)
        .onChange(of: eventTime) { _, _ in snapshot = nil; error = "" }
        .onChange(of: peopleStore.currentPerson) { _, _ in snapshot = nil; error = "" }
    }
}
