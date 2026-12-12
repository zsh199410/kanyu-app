import SwiftUI
import KanyuBaziEvidenceKit
import KanyuZiweiEvidence
import KanyuQimenEvidence
import KanyuSiteDateEvidenceKit

@MainActor
private struct ProfessionalFactsView: View {
    let title: String
    let receipt: String
    let facts: [LocalAIFact]
    var ownerID: UUID? = nil

    private var report: String {
        ([title, receipt, "以下为原生计算资料与传统规则记录，不代表经过科学验证的预测。"] +
          facts.map { $0.title + "：" + $0.value }).joined(separator: "\n")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(receipt).font(.footnote).foregroundStyle(Ky.sub)
            ForEach(facts) { fact in
                VStack(alignment: .leading, spacing: 4) {
                    Text(fact.title).font(.subheadline.weight(.semibold))
                    Text(fact.value).font(.footnote).textSelection(.enabled)
                }.frame(maxWidth: .infinity, alignment: .leading).kyCard()
            }
            AutoModuleAIPanel(title: title, facts: facts, rule: receipt,
                reportEvidence: report, reportOwnerID: ownerID)
            NavigationLink {
                LocalEvidenceReportView(title: title, report: report, ownerID: ownerID)
            } label: { Label("查看并导出完整资料", systemImage: "doc.text") }
                .buttonStyle(KyPrimaryButton())
        }
    }
}

@MainActor
struct ProfessionalWorkbenchView: View {
    @EnvironmentObject private var peopleStore: PeopleStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("五大专业工作台").font(KanyuV6.Typography.pageTitle)
                Text("独立证据模块与原生排盘联动，保留原算法、计算口径及资料来源。")
                    .font(.footnote).foregroundStyle(Ky.sub)
                if let person = peopleStore.currentPerson {
                    Text("当前命主：" + person.name).font(.headline).kyCard()
                    NavigationLink { ProfessionalNatalView(person: person, mode: .bazi) } label: {
                        Label("八字 Pro · 十神显藏与地支关系", systemImage: "list.bullet.rectangle")
                    }.buttonStyle(.bordered)
                    NavigationLink { ProfessionalNatalView(person: person, mode: .ziwei) } label: {
                        Label("紫微 Pro · 三方四正与飞化", systemImage: "moon.stars")
                    }.buttonStyle(.bordered)
                } else {
                    NavigationLink("选择命主") { PeopleView() }.buttonStyle(.bordered)
                }
                NavigationLink { ProfessionalQimenView() } label: {
                    Label("奇门 Pro · 双时局对照", systemImage: "square.grid.3x3")
                }.buttonStyle(.bordered)
                NavigationLink { ProfessionalSiteView() } label: {
                    Label("堪舆 Pro · 手选坐向及四层飞星", systemImage: "location.north.line")
                }.buttonStyle(.bordered)
                NavigationLink { ZejiView() } label: {
                    Label("择吉 Pro · 原生筛选与日期对照", systemImage: "calendar")
                }.buttonStyle(.bordered)
            }.padding(16)
        }.background(Ky.bg)
        .navigationTitle("专业工作台").navigationBarTitleDisplayMode(.inline)
    }
}

@MainActor
private struct ProfessionalNatalView: View {
    enum Mode { case bazi, ziwei }
    let person: Person
    let mode: Mode
    @EnvironmentObject private var peopleStore: PeopleStore
    @State private var focus = 0
    @State private var periodYear = Calendar(identifier: .gregorian).component(.year, from: Date())
    @State private var periodMonth = 1
    @State private var facts: [LocalAIFact] = []
    @State private var receipt = ""
    @State private var rules: LocalFactRules?
    @State private var error = ""

    private var current: Bool { peopleStore.currentPerson == person && rules == LocalFactRules.current }

    private func load() {
        facts = []; error = ""; rules = nil
        guard peopleStore.currentPerson == person else { error = "命主已改变，请重新进入。"; return }
        let currentRules = LocalFactRules.current
        let longitude = person.useLongitude ? person.longitude : nil
        do {
            switch mode {
            case .bazi:
                let chart = BaziEngine.cachedPaipan(clock: person.birthDate, gender: person.gender, longitude: longitude)
                let result = try ProfessionalEvidenceAdapter.bazi(chart)
                let pillarNames = ["年柱", "月柱", "日柱", "时柱"]
                facts = [LocalAIFact(id: "pillars", title: "四柱", value: result.pillars.joined(separator: " · "))]
                facts += result.counts.map { row in
                    let detail = row.occurrences.map { pillarNames[$0.pillar] + ($0.hidden ? "藏干" : "显干") + $0.stem }.joined(separator: "、")
                    return LocalAIFact(id: "god_" + row.god, title: row.god,
                        value: "显干 \(row.visible) · 藏干 \(row.hidden)" + (detail.isEmpty ? "" : " · " + detail))
                }
                facts += result.pairs.map { row in
                    LocalAIFact(id: "pair_\(row.first)_\(row.second)", title: pillarNames[row.first] + " × " + pillarNames[row.second],
                        value: row.branches + " · " + (row.relation ?? "原查表无关系"))
                }
                let names = ["木","火","土","金","水"]
                facts += result.elementPercents.enumerated().map { i, value in
                    LocalAIFact(id: "element_\(i)", title: names[i] + " · 原五行占比", value: String(format: "%.1f%%", value))
                }
                // Put the established rule receipts before the detailed counts for the local AI budget.
                let ruleFacts = ProfessionalBaziRuleEvidence.facts(chart: chart)
                facts.insert(contentsOf: ruleFacts, at: 1)
                receipt = "原八字引擎 · 晚子时口径 \(currentRules.baziSect) · 十神不计日主 · 原生格局、扶抑、调候、通关依据；传统初判非实证预测"
            case .ziwei:
                let chart = ZiweiEngine.cachedChart(clock: person.birthDate, gender: person.gender, longitude: longitude)
                let result = try ProfessionalEvidenceAdapter.ziwei(chart, focus: focus)
                facts = ([result.focus, result.opposite] + result.trines).map { p in
                    LocalAIFact(id: "palace_\(p.branch)", title: p.name,
                        value: p.stem + " · " + (p.stars.isEmpty ? "本宫无星曜记录" : p.stars.joined(separator: "、")) +
                        " · 大限 " + p.decadal.map(String.init).joined(separator: "–"))
                }
                facts += result.flights.map { row in
                    LocalAIFact(id: "flight_" + row.kind, title: "宫干化" + row.kind,
                        value: row.star + " → " + (row.target == "—" ? "原引擎未定位" : row.target))
                }
                let periodFacts = try ProfessionalZiweiPeriodEvidence.facts(chart: chart, year: periodYear, lunarMonth: periodMonth)
                facts.insert(contentsOf: periodFacts, at: 0)
                receipt = "原紫微引擎 · 地支序 \(focus) · 三方四正、宫干飞化、大限/流年/流月/小限 · \(periodYear)年农历\(periodMonth)月 · 闰月归下月 \(currentRules.leapNext) · 晚子换日 \(currentRules.lateZiNext)"
            }
            guard currentRules == LocalFactRules.current else { facts = []; return }
            rules = currentRules
        } catch { facts = []; self.error = "原生证据校验失败，未生成报告。" }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                Text(mode == .bazi ? "八字专业证据" : "紫微专业证据").font(KanyuV6.Typography.pageTitle)
                Text(person.name).font(.headline)
                if mode == .ziwei {
                    Picker("地支宫位", selection: $focus) {
                        ForEach(0..<12, id: \.self) { i in Text(String(ZiweiCore.DZ[i]) + "宫").tag(i) }
                    }.onChange(of: focus) { _, _ in facts = []; rules = nil }
                    Stepper("流年 \(periodYear)", value: $periodYear, in: 1950...2100)
                        .onChange(of: periodYear) { _, _ in facts = []; rules = nil }
                    Stepper("农历流月 \(periodMonth)", value: $periodMonth, in: 1...12)
                        .onChange(of: periodMonth) { _, _ in facts = []; rules = nil }
                    Text("流年按原引擎年中定干支；流月使用农历月序，不另推闰月。出生前的年份不生成限运资料。")
                        .font(.caption).foregroundStyle(Ky.sub)
                }
                Button("生成原生证据") { load() }.buttonStyle(KyPrimaryButton())
                if !error.isEmpty { Text(error).foregroundStyle(Ky.cinnabar) }
                if current, !facts.isEmpty {
                    ProfessionalFactsView(title: mode == .bazi ? "八字专业证据" : "紫微专业证据",
                        receipt: receipt, facts: facts, ownerID: person.id)
                } else if !facts.isEmpty {
                    Text("命主或排盘口径改变，请重新生成。").foregroundStyle(Ky.cinnabar)
                }
            }.padding(16)
        }.background(Ky.bg).navigationTitle("专业证据").navigationBarTitleDisplayMode(.inline)
    }
}

@MainActor
private struct ProfessionalQimenView: View {
    @State private var subject = ProfessionalQimenSubject.wealth
    @State private var first = Date()
    @State private var second = Date().addingTimeInterval(7200)
    @State private var facts: [LocalAIFact] = []
    @State private var receipt = ""
    @State private var error = ""

    private func calculate() {
        facts = []; error = ""
        guard first != second,
              let a = QimenEngine.chart(for: first, longitude: nil, jigong: .kun2, angan: true),
              let b = QimenEngine.chart(for: second, longitude: nil, jigong: .kun2, angan: true) else {
            error = "请选择两个不同且受支持的事项时刻。"; return
        }
        let rule = a.receiptText() + " · 北京时间 · 八字晚子时 sect \(LocalFactRules.current.baziSect)"
        guard a.receiptText() == b.receiptText() else { error = "两局计算口径不同。"; return }
        let x = ProfessionalEvidenceAdapter.qimen(a, receipt: rule)
        let y = ProfessionalEvidenceAdapter.qimen(b, receipt: rule)
        do {
            let delta = try QimenEvidence.compare(x, y)
            receipt = rule + "\nA：" + DisplayTimeReceipt.beijing(first) + "\nB：" + DisplayTimeReceipt.beijing(second)
            facts = [LocalAIFact(id: "summary", title: "局数与值符值使",
                value: "A \(x.yang ? "阳" : "阴")遁\(x.ju)局 · 值符\(x.chief)宫 · 值使\(x.envoy)宫\nB \(y.yang ? "阳" : "阴")遁\(y.ju)局 · 值符\(y.chief)宫 · 值使\(y.envoy)宫")]
            let subjectFacts = ProfessionalQimenSubjectEvidence.facts(subject: subject, first: a, second: b)
            facts.append(contentsOf: subjectFacts)
            func detail(_ p: QimenEvidence.Palace) -> String {
                [p.ground, p.heaven ?? "—", p.star ?? "—", p.door ?? "—", p.god ?? "—",
                 "寄星：" + (p.hostedStar ?? "—"), "寄干：" + (p.hostedStem ?? "—"),
                 "标记：" + p.flags.joined(separator: "、")].joined(separator: " · ")
            }
            for row in delta {
                let p = try QimenEvidence.selected(x, palace: row.palace)
                let q = try QimenEvidence.selected(y, palace: row.palace)
                facts.append(LocalAIFact(id: "palace_\(row.palace)", title: "\(row.palace)宫",
                    value: "变化：" + (row.fields.isEmpty ? "无" : row.fields.joined(separator: "、")) +
                    "\nA " + detail(p) + "\nB " + detail(q)))
            }
        } catch { facts = []; self.error = "时局证据校验失败。" }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                Text("双时局对照").font(KanyuV6.Typography.pageTitle)
                VStack {
                    Picker("事项取证", selection: $subject) {
                        ForEach(ProfessionalQimenSubject.allCases) { item in Text(item.rawValue).tag(item) }
                    }
                    DatePicker("事项时间 A", selection: $first)
                    DatePicker("事项时间 B", selection: $second)
                    Button("比较两个时局") { calculate() }.buttonStyle(KyPrimaryButton())
                }.environment(\.timeZone, TimeZone(secondsFromGMT: 28800)!).kyCard()
                Text("固定同一传统起局口径，仅比较原生字段，不自动选出吉时。").font(.footnote).foregroundStyle(Ky.sub)
                if !error.isEmpty { Text(error).foregroundStyle(Ky.cinnabar) }
                if !facts.isEmpty { ProfessionalFactsView(title: "奇门双时局资料", receipt: receipt, facts: facts) }
            }.padding(16)
        }.background(Ky.bg).navigationTitle("奇门 Pro")
            .onChange(of: first) { _, _ in facts = []; error = "" }
            .onChange(of: second) { _, _ in facts = []; error = "" }
            .onChange(of: subject) { _, _ in facts = []; error = "" }
    }
}

@MainActor
private struct ProfessionalSiteView: View {
    @State private var sit = 0
    @State private var period = 9
    @State private var year = 2026
    @State private var facts: [LocalAIFact] = []
    @State private var receipt = ""
    @State private var error = ""

    private func calculate() {
        facts = []; error = ""
        let face = (sit + 12) % 24
        let s = CompassMath.mountains[sit], f = CompassMath.mountains[face]
        let chart = FengshuiEngine.chart(period: period, sitMountain: s,
            sitPalace: CompassMath.palace(for: Double(sit) * 15), faceMountain: f,
            facePalace: CompassMath.palace(for: Double(face) * 15))
        do {
            let rows = try ProfessionalEvidenceAdapter.site(chart, annualYear: year)
            receipt = "手选（非实测） · 坐 \(s) 向 \(f) · \(period)运 · 流年 \(year) · 原生玄空飞星下卦"
            facts = rows.map { p in LocalAIFact(id: "site_" + p.name, title: p.name + "宫",
                value: "运星 \(p.base) · 山星 \(p.mountain) · 向星 \(p.facing) · 年星 \(p.annual)") }
        } catch { self.error = "四层九宫证据校验失败。" }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                Text("四层飞星资料").font(KanyuV6.Typography.pageTitle)
                VStack {
                    Picker("手选坐山", selection: $sit) {
                        ForEach(0..<24, id: \.self) { i in Text(CompassMath.mountains[i]).tag(i) }
                    }
                    Text("对向：" + CompassMath.mountains[(sit + 12) % 24])
                    Stepper("元运 \(period)", value: $period, in: 1...9)
                    Stepper("流年 \(year)", value: $year, in: 2000...2050)
                    Button("生成四层飞星") { calculate() }.buttonStyle(KyPrimaryButton())
                }.kyCard()
                if !error.isEmpty { Text(error).foregroundStyle(Ky.cinnabar) }
                if !facts.isEmpty { ProfessionalFactsView(title: "堪舆四层飞星资料", receipt: receipt, facts: facts) }
            }.padding(16)
        }.background(Ky.bg).navigationTitle("堪舆 Pro")
            .onChange(of: sit) { _, _ in facts = [] }
            .onChange(of: period) { _, _ in facts = [] }
            .onChange(of: year) { _, _ in facts = [] }
    }
}

struct ProfessionalDateContext {
    let snapshot: DateEvidence.Snapshot
    let person: Person?
    let rules: LocalFactRules

    func matches(person: Person?, event: String, horizon: Int) -> Bool {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 28800)!
        return self.person == person && rules == LocalFactRules.current &&
            snapshot.event == event && snapshot.horizon == horizon &&
            calendar.isDate(snapshot.start, inSameDayAs: Date())
    }
}

@MainActor
struct ProfessionalDateComparisonView: View {
    let context: ProfessionalDateContext
    @EnvironmentObject private var peopleStore: PeopleStore
    @State private var ids: [String] = []

    private var valid: Bool {
        let person = context.person.flatMap { p in peopleStore.people.first { $0.id == p.id } }
        return (context.person == nil || person != nil) &&
            context.matches(person: person, event: context.snapshot.event, horizon: context.snapshot.horizon)
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                Text("择吉候选对照").font(KanyuV6.Typography.pageTitle)
                Text("事项：" + context.snapshot.event + " · 选 2–4 项 · 保留原筛选结果")
                    .font(.footnote).foregroundStyle(Ky.sub)
                if !valid {
                    Text("命主、日期或口径改变，请返回择吉重新筛选。").foregroundStyle(Ky.cinnabar)
                } else {
                    ForEach(context.snapshot.candidates, id: \.id) { candidate in
                        Button {
                            if ids.contains(candidate.id) { ids.removeAll { $0 == candidate.id } }
                            else if ids.count < 4 { ids.append(candidate.id) }
                        } label: {
                            HStack {
                                Image(systemName: ids.contains(candidate.id) ? "checkmark.circle.fill" : "circle")
                                Text(candidate.id)
                                Spacer()
                                if candidate.nativeSpecial { Text("原生专属标记").font(.caption) }
                            }.frame(minHeight: 44)
                        }.buttonStyle(.plain).disabled(ids.count == 4 && !ids.contains(candidate.id)).kyCard()
                    }
                    if let selected = try? DateEvidence.compare(context.snapshot, ids: ids,
                        event: context.snapshot.event, owner: context.snapshot.owner, receipt: context.snapshot.receipt) {
                        ProfessionalFactsView(title: "择吉日期对照资料",
                            receipt: context.snapshot.receipt + " · " + context.snapshot.event,
                            facts: selected.map { row in LocalAIFact(id: row.id, title: row.id,
                                value: row.yi + "\n" + row.ji + "\n原生专属标记：" + (row.nativeSpecial ? "是" : "否")) },
                            ownerID: context.snapshot.owner)
                    }
                }
            }.padding(16)
        }.background(Ky.bg).navigationTitle("择吉 Pro")
    }
}
