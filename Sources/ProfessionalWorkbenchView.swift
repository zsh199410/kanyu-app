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
    @State private var query = ""
    @State private var showReceipt = false
    @FocusState private var searchFocused: Bool

    private var visibleFacts: [LocalAIFact] {
        let keyword = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !keyword.isEmpty else { return facts }
        return facts.filter { $0.title.localizedStandardContains(keyword) || $0.value.localizedStandardContains(keyword) }
    }

    private var report: String {
        ([title, receipt, "以下为原生计算资料与传统规则记录，不代表经过科学验证的预测。"] +
          facts.map { $0.title + "：" + $0.value }).joined(separator: "\n")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: KanyuV6.Metric.rowGap) {
            DisclosureGroup("计算口径与来源".scriptConverted, isExpanded: $showReceipt) {
                Text(receipt).font(.footnote).foregroundStyle(Ky.sub).textSelection(.enabled)
            }.tint(Ky.qingdai).kyCard()
            VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceS) {
                HStack {
                    Text("原生资料".scriptConverted).font(.headline)
                    Spacer()
                    Text("\(visibleFacts.count)/\(facts.count) 条".scriptConverted).font(.caption).foregroundStyle(Ky.sub)
                }
                TextField("查找资料标题或正文".scriptConverted, text: $query)
                    .focused($searchFocused)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .submitLabel(.search)
                    .kyFormField(focused: searchFocused)
                    .accessibilityIdentifier("professional.fact.search")
                Text("搜索只影响当前列表，不改变 AI 输入或完整报告。".scriptConverted)
                    .font(.caption2).foregroundStyle(Ky.sub)
            }.kyCard()
            if visibleFacts.isEmpty {
                KanyuV6EmptyState(symbol: "magnifyingglass", title: "没有匹配资料",
                    message: "换个关键词试试，或清空检索词查看全部原生资料。")
            }
            ForEach(visibleFacts) { fact in
                VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceXS) {
                    Text(fact.title).font(.subheadline.weight(.semibold))
                    Text(fact.value).font(.footnote).textSelection(.enabled)
                }.frame(maxWidth: .infinity, alignment: .leading).kyCard()
            }
            AutoModuleAIPanel(title: title, facts: facts, rule: receipt,
                reportEvidence: report, reportOwnerID: ownerID)
            NavigationLink {
                ProfessionalDeepAnalysisView(title: title, receipt: receipt, facts: facts, ownerID: ownerID)
            } label: { Label("本地 AI 深度解读".scriptConverted, systemImage: "brain") }
                .buttonStyle(KanyuV6SecondaryButton())
                .accessibilityIdentifier("professional.deepAnalysis")
            NavigationLink {
                LocalEvidenceReportView(title: title, report: report, ownerID: ownerID)
            } label: { Label("查看并导出完整资料".scriptConverted, systemImage: "doc.text") }
                .buttonStyle(KyPrimaryButton())
                .accessibilityIdentifier("professional.exportReport")
        }
    }
}

@MainActor
struct ProfessionalWorkbenchView: View {
    @EnvironmentObject private var peopleStore: PeopleStore
    /// 660 最近使用入口 id（只存入口 id，封顶 4）；主分组顺序不变，
    /// 最近使用只在顶部多一节快捷入口，不重排原有卡片。
    @AppStorage("kanyu.workbench.recentEntries") private var recentRaw = ""
    private var recentEntries: [String] {
        recentRaw.split(separator: "\n").map(String.init).filter { !$0.isEmpty }
    }
    /// 最近使用更新（纯函数）：新用置顶、去重、封顶 4，未知 id 不记。
    nonisolated static func updatedRecentEntries(_ recent: [String],
                                                 adding id: String,
                                                 limit: Int = 4) -> [String] {
        let known = ["bazi", "ziwei", "qimen", "site", "date", "three",
                     "classics", "archive", "backupCheck", "perf"]
        guard known.contains(id) else { return recent }
        return Array(([id] + recent.filter { $0 != id }).prefix(limit))
    }
    /// 661 最近使用可见项（纯函数）：无命主时八字/紫微不显示，
    /// 未知 id 不显示；全被滤掉时顶部整节不出现。
    nonisolated static func visibleRecentEntries(
        _ recent: [String], hasPerson: Bool) -> [String] {
        recent.filter { id in
            entryTitles[id] != nil
                && (hasPerson || (id != "bazi" && id != "ziwei"))
        }
    }
    /// 662 最近使用被滤掉的个数（纯函数）：无命主时的八字/紫微
    /// 与未知 id；只作明示，不删记录，选回命主即恢复显示。
    nonisolated static func hiddenRecentCount(
        _ recent: [String], hasPerson: Bool) -> Int {
        recent.count - visibleRecentEntries(recent, hasPerson: hasPerson).count
    }
    private func recordUse(_ id: String) {
        recentRaw = Self.updatedRecentEntries(recentEntries, adding: id)
            .joined(separator: "\n")
    }
    private static let entryTitles: [String: (String, String, String)] = [
        "bazi": ("八字 Pro", "十神显藏、格局与五行依据", "list.bullet.rectangle"),
        "ziwei": ("紫微 Pro", "三方四正、四化与多层限运", "moon.stars"),
        "qimen": ("奇门 Pro", "七类事项、双时局对照", "square.grid.3x3"),
        "site": ("堪舆 Pro", "罗盘、案件测点、户型与飞星", "location.north.line"),
        "date": ("择吉 Pro", "原生筛选、多条件日期对照", "calendar"),
        "three": ("三术联合工作台", "本命与事项分层、五主题联合证据", "circle.hexagongrid"),
        "classics": ("离线古籍智库", "原文、出处与校勘检索", "books.vertical"),
        "archive": ("资料报告归档", "查看已主动保存的 PDF 资料", "doc.text"),
        "backupCheck": ("备份完整性自检", "只读校验备份 ZIP 清单与 SHA-256，不恢复不覆盖", "checkmark.shield"),
        "perf": ("性能记录", "启动、排盘、检索、长图最近耗时（只读）", "gauge.with.dots.needle.33percent"),
    ]
    @ViewBuilder
    private func recentLink(_ id: String) -> some View {
        if let meta = Self.entryTitles[id] {
            let card = ProfessionalNavigationCard(
                title: meta.0, subtitle: meta.1, symbol: meta.2)
            Group {
                switch id {
                case "bazi":
                    if let person = peopleStore.currentPerson {
                        NavigationLink { ProfessionalNatalView(person: person, mode: .bazi) } label: { card }
                    }
                case "ziwei":
                    if let person = peopleStore.currentPerson {
                        NavigationLink { ProfessionalNatalView(person: person, mode: .ziwei) } label: { card }
                    }
                case "qimen":
                    NavigationLink { ProfessionalQimenView() } label: { card }
                case "site":
                    NavigationLink { ProfessionalSiteView() } label: { card }
                case "date":
                    NavigationLink { ZejiView() } label: { card }
                case "three":
                    NavigationLink { ThreeScopeWorkbench() } label: { card }
                case "classics":
                    NavigationLink { LocalClassicsResearchView() } label: { card }
                case "archive":
                    NavigationLink { EvidenceReportArchiveView() } label: { card }
                case "backupCheck":
                    NavigationLink { BackupSelfCheckView() } label: { card }
                case "perf":
                    NavigationLink { KyPerfPanelView() } label: { card }
                default:
                    EmptyView()
                }
            }
            .buttonStyle(KyPressButtonStyle())
            .accessibilityIdentifier("professional.recent.\(id)")
            .simultaneousGesture(TapGesture().onEnded { recordUse(id) })
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceM) {
                Text("五大专业工作台".scriptConverted).font(KanyuV6.Typography.pageTitle)
                Text("独立证据模块与原生排盘联动，保留原算法、计算口径及资料来源。".scriptConverted)
                    .font(KanyuV6.Typography.caption).foregroundStyle(Ky.sub).lineSpacing(KanyuV6.Typography.calloutLineSpacing)
                VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceS) {
                    Text("当前命主".scriptConverted).font(.caption).foregroundStyle(Ky.sub)
                    if let person = peopleStore.currentPerson {
                        Text(person.name.isEmpty ? "未命名命主".scriptConverted : person.name)
                            .font(KanyuV6.Typography.cardTitle)
                            .fixedSize(horizontal: false, vertical: true)
                    } else {
                        Text("尚未选择命主".scriptConverted).font(.headline)
                    }
                    NavigationLink("选择或管理命主".scriptConverted) { PeopleView() }
                        .buttonStyle(KanyuV6SecondaryButton())
                    Text("八字和紫微使用当前人物；奇门按事项时间，堪舆按坐向。".scriptConverted)
                        .font(.caption).foregroundStyle(Ky.sub)
                }.kyCard()
                let visibleRecent = Self.visibleRecentEntries(
                    recentEntries, hasPerson: peopleStore.currentPerson != nil)
                if !visibleRecent.isEmpty {
                    HStack {
                        KanyuV6SectionHeader(title: "最近使用")
                        Spacer()
                        Button("清除".scriptConverted) { recentRaw = "" }
                            .buttonStyle(KanyuV6GhostButton())
                            .accessibilityLabel("清除最近使用记录".scriptConverted)
                            .accessibilityIdentifier("professional.recent.clear")
                    }
                    ForEach(visibleRecent, id: \.self) { id in
                        recentLink(id)
                    }
                }
                let hiddenRecent = Self.hiddenRecentCount(
                    recentEntries, hasPerson: peopleStore.currentPerson != nil)
                if hiddenRecent > 0 {
                    Text("另有 \(hiddenRecent) 个最近入口当前不显示（未选命主或未知入口），记录未删。".scriptConverted)
                        .font(.caption).foregroundStyle(Ky.sub)
                        .accessibilityIdentifier("professional.recent.hidden")
                }
                KanyuV6SectionHeader(title: "本命专业分析")
                if let person = peopleStore.currentPerson {
                    NavigationLink { ProfessionalNatalView(person: person, mode: .bazi) } label: {
                        ProfessionalNavigationCard(title: "八字 Pro", subtitle: "十神显藏、格局与五行依据", symbol: "list.bullet.rectangle", staggerIndex: 1)
                    }.buttonStyle(KyPressButtonStyle()).accessibilityIdentifier("professional.bazi")
                        .simultaneousGesture(TapGesture().onEnded { recordUse("bazi") })
                    NavigationLink { ProfessionalNatalView(person: person, mode: .ziwei) } label: {
                        ProfessionalNavigationCard(title: "紫微 Pro", subtitle: "三方四正、四化与多层限运", symbol: "moon.stars", staggerIndex: 2)
                    }.buttonStyle(KyPressButtonStyle()).accessibilityIdentifier("professional.ziwei")
                        .simultaneousGesture(TapGesture().onEnded { recordUse("ziwei") })
                } else {
                    KanyuV6EmptyState(
                        symbol: "person.crop.circle.badge.questionmark",
                        title: "还没有选择命主",
                        message: "选择人物后可进入八字、紫微专业分析；奇门、堪舆、择吉不依赖命主，可直接使用。")
                        .kyCard()
                }
                KanyuV6SectionHeader(title: "事项与空间")
                NavigationLink { ProfessionalQimenView() } label: {
                    ProfessionalNavigationCard(title: "奇门 Pro", subtitle: "七类事项、双时局对照", symbol: "square.grid.3x3", staggerIndex: 3)
                }.buttonStyle(KyPressButtonStyle()).accessibilityIdentifier("professional.qimen")
                    .simultaneousGesture(TapGesture().onEnded { recordUse("qimen") })
                NavigationLink { ProfessionalSiteView() } label: {
                    ProfessionalNavigationCard(title: "堪舆 Pro", subtitle: "罗盘、案件测点、户型与飞星", symbol: "location.north.line", staggerIndex: 4)
                }.buttonStyle(KyPressButtonStyle()).accessibilityIdentifier("professional.site")
                    .simultaneousGesture(TapGesture().onEnded { recordUse("site") })
                NavigationLink { ZejiView() } label: {
                    ProfessionalNavigationCard(title: "择吉 Pro", subtitle: "原生筛选、多条件日期对照", symbol: "calendar", staggerIndex: 5)
                }.buttonStyle(KyPressButtonStyle()).accessibilityIdentifier("professional.date")
                    .simultaneousGesture(TapGesture().onEnded { recordUse("date") })
                KanyuV6SectionHeader(title: "联合研读与资料")
                NavigationLink { ThreeScopeWorkbench() } label: {
                    ProfessionalNavigationCard(title: "三术联合工作台", subtitle: "本命与事项分层、五主题联合证据", symbol: "circle.hexagongrid", staggerIndex: 6)
                }.buttonStyle(KyPressButtonStyle()).accessibilityIdentifier("professional.three")
                    .simultaneousGesture(TapGesture().onEnded { recordUse("three") })
                NavigationLink { LocalClassicsResearchView() } label: {
                    ProfessionalNavigationCard(title: "离线古籍智库", subtitle: "原文、出处与校勘检索", symbol: "books.vertical", staggerIndex: 7)
                }.buttonStyle(KyPressButtonStyle()).accessibilityIdentifier("professional.classics")
                    .simultaneousGesture(TapGesture().onEnded { recordUse("classics") })
                NavigationLink { EvidenceReportArchiveView() } label: {
                    ProfessionalNavigationCard(title: "资料报告归档", subtitle: "查看已主动保存的 PDF 资料", symbol: "doc.text", staggerIndex: 8)
                }.buttonStyle(KyPressButtonStyle()).accessibilityIdentifier("professional.archive")
                    .simultaneousGesture(TapGesture().onEnded { recordUse("archive") })
                NavigationLink { BackupSelfCheckView() } label: {
                    ProfessionalNavigationCard(title: "备份完整性自检", subtitle: "只读校验备份 ZIP 清单与 SHA-256，不恢复不覆盖", symbol: "checkmark.shield", staggerIndex: 9)
                }.buttonStyle(KyPressButtonStyle()).accessibilityIdentifier("professional.backupCheck")
                    .simultaneousGesture(TapGesture().onEnded { recordUse("backupCheck") })
                NavigationLink { KyPerfPanelView() } label: {
                    ProfessionalNavigationCard(title: "性能记录", subtitle: "启动、排盘、检索、长图最近耗时（只读）", symbol: "gauge.with.dots.needle.33percent", staggerIndex: 10)
                }.buttonStyle(KyPressButtonStyle()).accessibilityIdentifier("professional.perf")
                    .simultaneousGesture(TapGesture().onEnded { recordUse("perf") })
            }.padding(KanyuV6.Metric.pageInset)
        }.background(Ky.bg)
        .navigationTitle("专业工作台".scriptConverted).navigationBarTitleDisplayMode(.inline)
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
        let span = KyPerf.begin(mode == .bazi ? .paipanBazi : .paipanZiwei)
        defer { span.end(count: facts.count) }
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
                        value: [p.stem, " · ", (p.stars.isEmpty ? "本宫无星曜记录" : p.stars.joined(separator: "、")),
                                " · 大限 ", p.decadal.map(String.init).joined(separator: "–")].joined())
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
            LazyVStack(alignment: .leading, spacing: KanyuV6.Metric.spaceM) {
                Text((mode == .bazi ? "八字专业证据" : "紫微专业证据").scriptConverted).font(KanyuV6.Typography.pageTitle)
                Text(person.name).font(.headline)
                if mode == .ziwei {
                    Picker("地支宫位".scriptConverted, selection: $focus) {
                        ForEach(0..<12, id: \.self) { i in Text((String(ZiweiCore.DZ[i]) + "宫").scriptConverted).tag(i) }
                    }.sensoryFeedback(.selection, trigger: focus).onChange(of: focus) { _, _ in facts = []; rules = nil }
                    Stepper("流年 \(periodYear)".scriptConverted, value: $periodYear, in: 1950...2100).tint(Ky.qingdai).accessibilityValue("\(periodYear)年".scriptConverted)
                        .onChange(of: periodYear) { _, _ in facts = []; rules = nil }
                    Stepper("农历流月 \(periodMonth)".scriptConverted, value: $periodMonth, in: 1...12).tint(Ky.qingdai).accessibilityValue("\(periodMonth)月".scriptConverted)
                        .onChange(of: periodMonth) { _, _ in facts = []; rules = nil }
                    Text("流年按原引擎年中定干支；流月使用农历月序，不另推闰月。出生前的年份不生成限运资料。".scriptConverted)
                        .font(.caption).foregroundStyle(Ky.sub)
                }
                Button("生成原生证据".scriptConverted) { load() }.buttonStyle(KyPrimaryButton())
                if !error.isEmpty { Text(error.scriptConverted).foregroundStyle(Ky.cinnabar) }
                if current, !facts.isEmpty {
                    ProfessionalFactsView(title: mode == .bazi ? "八字专业证据" : "紫微专业证据",
                        receipt: receipt, facts: facts, ownerID: person.id)
                } else if !facts.isEmpty {
                    Text("命主或排盘口径改变，请重新生成。".scriptConverted).foregroundStyle(Ky.cinnabar)
                }
            }.padding(KanyuV6.Metric.pageInset)
        }.background(Ky.bg).scrollDismissesKeyboard(.interactively).navigationTitle("专业证据".scriptConverted).navigationBarTitleDisplayMode(.inline)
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
        let span = KyPerf.begin(.paipanQimen)
        defer { span.end(count: facts.count) }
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
            receipt = [rule, "\nA：", DisplayTimeReceipt.beijing(first), "\nB：", DisplayTimeReceipt.beijing(second)].joined()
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
                    value: ["变化：", (row.fields.isEmpty ? "无" : row.fields.joined(separator: "、")),
                            "\nA ", detail(p), "\nB ", detail(q)].joined()))
            }
        } catch { facts = []; self.error = "时局证据校验失败。" }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: KanyuV6.Metric.spaceM) {
                Text("双时局对照".scriptConverted).font(KanyuV6.Typography.pageTitle)
                VStack {
                    Picker("事项取证".scriptConverted, selection: $subject) {
                        ForEach(ProfessionalQimenSubject.allCases) { item in Text(item.rawValue.scriptConverted).tag(item) }
                    }.sensoryFeedback(.selection, trigger: subject)
                    DatePicker("事项时间 A".scriptConverted, selection: $first)
                    DatePicker("事项时间 B".scriptConverted, selection: $second)
                    Button("比较两个时局".scriptConverted) { calculate() }.buttonStyle(KyPrimaryButton())
                }.environment(\.timeZone, TimeZone(secondsFromGMT: 28800)!).kyCard()
                Text("固定同一传统起局口径，仅比较原生字段，不自动选出吉时。".scriptConverted).font(.footnote).foregroundStyle(Ky.sub)
                if !error.isEmpty { Text(error.scriptConverted).foregroundStyle(Ky.cinnabar) }
                if !facts.isEmpty { ProfessionalFactsView(title: "奇门双时局资料", receipt: receipt, facts: facts) }
            }.padding(KanyuV6.Metric.pageInset)
        }.background(Ky.bg).scrollDismissesKeyboard(.interactively).navigationTitle("奇门 Pro".scriptConverted)
            .onChange(of: first) { _, _ in facts = []; error = "" }
            .onChange(of: second) { _, _ in facts = []; error = "" }
            .onChange(of: subject) { _, _ in facts = []; error = "" }
    }
}

@MainActor
private struct ProfessionalSiteView: View {
    @EnvironmentObject private var lockStore: CompassLockStore
    @EnvironmentObject private var store: SurveyStore
    @State private var source = 0
    @State private var caseID: UUID?
    @State private var sit = 0
    @State private var period = 9
    @State private var year = 2026
    @State private var facts: [LocalAIFact] = []
    @State private var generated: ProfessionalFloorOrientation?
    @State private var error = ""

    private var orientation: ProfessionalFloorOrientation? {
        if source == 0 {
            return .init(sit: CompassMath.mountains[sit], period: period, year: year, receipt: "手选（非实测）")
        }
        if source == 1, let l = lockStore.lock {
            return measured(degree: l.trueNorth, accuracy: l.accuracy, spread: l.spread, tilt: l.tilt,
                date: l.timestamp, label: "罗盘锁定 · \(l.declinationSourceText) · 样本 \(l.samples)")
        }
        if source == 2, let c = store.cases.first(where: { $0.id == caseID }),
           let h = c.headings.last(where: { $0.pointName == "大门外朝内" && $0.trueNorth >= 0 }) {
            return measured(degree: h.trueNorth, accuracy: h.headingAccuracy, spread: h.sampleSpread, tilt: h.tiltDegrees,
                date: h.timestamp, label: "所选案件原测点 · 大门外朝内",
                sourceIdentity: c.id.uuidString + "/" + h.id.uuidString)
        }
        return nil
    }

    private func measured(degree: Double, accuracy: Double, spread: Double, tilt: Double, date: Date, label: String, sourceIdentity: String? = nil) -> ProfessionalFloorOrientation? {
        guard degree.isFinite, (0..<360).contains(degree) else { return nil }
        let quality = ProfessionalSiteQuality.describe(accuracy: accuracy, spread: spread, tilt: tilt)
        let bearing = String(format: "%.1f°", degree)
        let receipt = [label, " · 真北 ", bearing, " · ", DisplayTimeReceipt.beijing(date), " · ", quality].joined()
        return .init(sit: CompassMath.mountain(for: degree), period: period, year: year, receipt: receipt, sourceIdentity: sourceIdentity)
    }

    private func calculate() {
        facts = []; generated = nil; error = ""
        guard let o = orientation, let idx = CompassMath.mountains.firstIndex(of: o.sit) else {
            error = "没有有效坐向，请先锁定实测或选择有大门测点的案件。"; return
        }
        let face = (idx + 12) % 24
        let chart = FengshuiEngine.chart(period: o.period, sitMountain: o.sit,
            sitPalace: CompassMath.palace(for: Double(idx) * 15), faceMountain: CompassMath.mountains[face],
            facePalace: CompassMath.palace(for: Double(face) * 15))
        do {
            let rows = try ProfessionalEvidenceAdapter.site(chart, annualYear: o.year)
            let eight = FengshuiEngine.youNian(house: CompassMath.palace(for: Double(idx) * 15))
            facts = rows.map { p in
                let stars = "运星 \(p.base) · 山星 \(p.mountain) · 向星 \(p.facing) · 年星 \(p.annual)"
                return LocalAIFact(id: "site_" + p.name, title: p.name + "宫",
                    value: stars + " · 八宅 " + (eight[p.name] ?? "中宫不列"))
            }
            generated = o
        } catch { self.error = "四层九宫证据校验失败。" }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: KanyuV6.Metric.spaceM) {
                Text("实测与户型联动".scriptConverted).font(KanyuV6.Typography.pageTitle)
                VStack(alignment: .leading) {
                    Picker("坐向来源".scriptConverted, selection: $source) {
                        Text("手选".scriptConverted).tag(0); Text("罗盘锁定".scriptConverted).tag(1); Text("案件测点".scriptConverted).tag(2)
                    }.pickerStyle(.segmented).tint(Ky.qingdai)
                    .sensoryFeedback(.selection, trigger: source)
                    if source == 0 {
                        Picker("手选坐山".scriptConverted, selection: $sit) {
                            ForEach(0..<24, id: \.self) { i in Text(CompassMath.mountains[i]).tag(i) }
                        }.sensoryFeedback(.selection, trigger: sit)
                    } else if source == 1 {
                        NavigationLink("打开实测罗盘并锁定".scriptConverted) { CompassStandaloneView() }.buttonStyle(.bordered)
                    } else {
                        Picker("案件".scriptConverted, selection: $caseID) {
                            Text("请选择".scriptConverted).tag(UUID?.none)
                            ForEach(store.cases) { c in Text(c.surveyCase.name).tag(Optional(c.id)) }
                        }.sensoryFeedback(.selection, trigger: caseID)
                        Text("只读取所选案件最后一条大门外朝内记录，不修改案件。".scriptConverted).font(.caption)
                    }
                    if let o = orientation {
                        Text(o.receipt).font(.caption).foregroundStyle(Ky.sub)
                        Text((["坐向：", o.sit, "山", o.face, "向"].joined()).scriptConverted)
                    }
                    Stepper("元运 \(period)".scriptConverted, value: $period, in: 1...9).tint(Ky.qingdai).accessibilityValue("\(period)运".scriptConverted)
                    Stepper("流年 \(year)".scriptConverted, value: $year, in: 2000...2050).tint(Ky.qingdai).accessibilityValue("\(year)年".scriptConverted)
                    Button("生成四层飞星及八宅".scriptConverted) { calculate() }.buttonStyle(KyPrimaryButton())
                }.kyCard()
                if !error.isEmpty { Text(error.scriptConverted).foregroundStyle(Ky.cinnabar) }
                if let o = generated, o == orientation, !facts.isEmpty {
                    NavigationLink {
                        FloorPlanOverlayView(professionalOrientation: o)
                    } label: { Label("导入户型并使用本次坐向".scriptConverted, systemImage: "square.grid.3x3") }
                        .buttonStyle(.bordered)
                    ProfessionalFactsView(title: "堪舆四层飞星资料", receipt: o.fullReceipt, facts: facts)
                } else if generated != nil {
                    Text("坐向、元运或来源已改变，请重新生成。".scriptConverted).foregroundStyle(Ky.cinnabar)
                }
            }.padding(KanyuV6.Metric.pageInset)
        }.background(Ky.bg).scrollDismissesKeyboard(.interactively).navigationTitle("堪舆 Pro".scriptConverted)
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
    @State private var weekend = false
    @State private var special = false
    @State private var avoidJi = true
    @State private var secondary = ""

    private var filtered: [DateEvidence.Candidate] {
        context.snapshot.candidates.filter { row in
            let info = AlmanacLunarCache.dayInfo(for: row.date)
            return ProfessionalDateFilter.matches(date: row.date, nativeSpecial: row.nativeSpecial,
                yi: info.dayYi, ji: info.dayJi, event: context.snapshot.event,
                secondary: secondary, weekend: weekend, special: special, avoidJi: avoidJi)
        }
    }

    private var filterReceipt: String {
        ["周末：", (weekend ? "仅周末" : "不限"), " · 专属：", (special ? "仅原生标记" : "不限"),
         " · 排除事项忌：", (avoidJi ? "是" : "否"), " · 兼办：", (secondary.isEmpty ? "无" : secondary)].joined()
    }

    private var valid: Bool {
        let person = context.person.flatMap { p in peopleStore.people.first { $0.id == p.id } }
        return (context.person == nil || person != nil) &&
            context.matches(person: person, event: context.snapshot.event, horizon: context.snapshot.horizon)
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: KanyuV6.Metric.spaceM) {
                Text("择吉候选对照".scriptConverted).font(KanyuV6.Typography.pageTitle)
                Text(("事项：" + context.snapshot.event + " · 选 2–4 项 · 保留原筛选结果").scriptConverted)
                    .font(.footnote).foregroundStyle(Ky.sub)
                if !valid {
                    Text("命主、日期或口径改变，请返回择吉重新筛选。".scriptConverted).foregroundStyle(Ky.cinnabar)
                } else {
                    VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceS) {
                        Toggle("仅周末".scriptConverted, isOn: $weekend).tint(Ky.qingdai).sensoryFeedback(.selection, trigger: weekend)
                        Toggle("仅原生专属标记".scriptConverted, isOn: $special).tint(Ky.qingdai).sensoryFeedback(.selection, trigger: special).disabled(context.person == nil)
                        Toggle("排除同时列入忌的主事项".scriptConverted, isOn: $avoidJi).tint(Ky.qingdai).sensoryFeedback(.selection, trigger: avoidJi)
                        Picker("兼办事项（同日宜且不忌）".scriptConverted, selection: $secondary) {
                            Text("不限".scriptConverted).tag("")
                            ForEach(["嫁娶","纳采","开市","入宅","移徙","安葬","动土","出行","祈福","修造","立券","交易"].filter { $0 != context.snapshot.event }, id: \.self) { Text($0.scriptConverted).tag($0) }
                        }.sensoryFeedback(.selection, trigger: secondary)
                        Text("符合条件 \(filtered.count) / 原候选 \(context.snapshot.candidates.count)".scriptConverted).font(.caption)
                    }.kyCard()
                    ForEach(filtered, id: \.id) { candidate in
                        Button {
                            if ids.contains(candidate.id) { ids.removeAll { $0 == candidate.id } }
                            else if ids.count < 4 { ids.append(candidate.id) }
                        } label: {
                            HStack {
                                Image(systemName: ids.contains(candidate.id) ? "checkmark.circle.fill" : "circle").foregroundStyle(ids.contains(candidate.id) ? Ky.qingdai : Ky.sub).accessibilityHidden(true)
                                Text(candidate.id)
                                Spacer()
                                if candidate.nativeSpecial { Text("原生专属标记".scriptConverted).font(.caption) }
                            }.frame(minHeight: 44)
                        }.buttonStyle(KyPressButtonStyle()).disabled(ids.count == 4 && !ids.contains(candidate.id)).accessibilityAddTraits(ids.contains(candidate.id) ? .isSelected : []).kyCard()
                    }
                    if Set(ids).isSubset(of: Set(filtered.map(\.id))),
                       let selected = try? DateEvidence.compare(context.snapshot, ids: ids,
                        event: context.snapshot.event, owner: context.snapshot.owner, receipt: context.snapshot.receipt) {
                        ProfessionalFactsView(title: "择吉日期对照资料",
                            receipt: [context.snapshot.receipt, " · ", context.snapshot.event, " · ", filterReceipt].joined(),
                            facts: selected.map { row in
                            let info = AlmanacLunarCache.dayInfo(for: row.date)
                            let why = ProfessionalDateFilter.explain(date: row.date, nativeSpecial: row.nativeSpecial,
                                yi: info.dayYi, ji: info.dayJi, event: context.snapshot.event,
                                secondary: secondary, weekend: weekend, special: special, avoidJi: avoidJi)
                            return LocalAIFact(id: row.id, title: row.id,
                                    value: ["大白话：先看这天宜忌原文，再看每个筛选条件为何命中；条件全过才入选，不替人取舍。\n",
                                            row.yi, "\n", row.ji, "\n原生专属标记：", (row.nativeSpecial ? "是" : "否"),
                                            "\n\n", why.joined(separator: "\n")].joined())
                        } + [LocalAIFact(id: "multi_person_note", title: "多命主冲突核查",
                            value: "本次快照仅含当前命主的原生专属标记，其他命主的宜忌/冲煞不在快照数据内，未做多人对照，不补造；需多人同看时逐人重新筛选对照。")],
                            ownerID: context.snapshot.owner)
                    }
                }
            }.padding(KanyuV6.Metric.pageInset)
        }.background(Ky.bg).scrollDismissesKeyboard(.interactively).navigationTitle("择吉 Pro".scriptConverted)
            .onChange(of: weekend) { _, _ in ids = [] }
            .onChange(of: special) { _, _ in ids = [] }
            .onChange(of: avoidJi) { _, _ in ids = [] }
            .onChange(of: secondary) { _, _ in ids = [] }
    }
}
