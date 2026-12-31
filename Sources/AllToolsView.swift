import SwiftUI
import Foundation

struct ContextualToolDestination: View {
    let item: ToolItem
    @EnvironmentObject var peopleStore: PeopleStore
    @State private var showingNewPerson = false
    static let chartRequiredIDs: Set<String> = [
        "astro", "yearly", "interpret", "chartdepth", "poster", "chenggu", "lucky", "annual"
    ]


    var body: some View {
        content.sheet(isPresented: $showingNewPerson) {
            PersonFormView(store: peopleStore, person: Person(name: "", birthEpoch: Date().timeIntervalSince1970),
                           onSaved: { showingNewPerson = false })
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(KanyuV6.Metric.cardRadius)
            .presentationBackground(Ky.bg)
        }
    }

    @ViewBuilder private var content: some View {
        if Self.chartRequiredIDs.contains(item.id), peopleStore.currentPerson == nil {
            VStack(spacing: KanyuV6.Metric.cardGap) {
                KyEmptyState(icon: "person.crop.circle.badge.questionmark", title: "请先选择人物档案",
                    message: "此工具需要出生资料。请先创建或选择人物。")
                Button("新建人物档案".scriptConverted) { showingNewPerson = true }
                    .buttonStyle(.borderedProminent).tint(Ky.qingdai).padding(.bottom, KanyuV6.Metric.sectionGap)
            }
        } else if let person = peopleStore.currentPerson {
            toolDestination(
                for: item,
                person: person,
                chart: BaziEngine.cachedPaipan(clock: person.birthDate, gender: person.gender,
                                         longitude: person.useLongitude ? person.longitude : nil)
            )
        } else {
            // Independent tools ignore the chart argument. A placeholder is never
            // presented as a person's chart; chart-dependent routes are blocked above.
            let placeholder = Person(name: "工具上下文", relation: "工具", gender: "M", birthEpoch: 0)
            toolDestination(for: item, person: placeholder,
                            chart: BaziEngine.paipan(clock: placeholder.birthDate,
                                                      gender: placeholder.gender, longitude: nil))
        }
    }
}

// 全部工具二级页（UI 2.0 P0 新建，2026-11-08）：收纳审计 §3.2 的全部专项工具，零删除。
// 分组：排盘／历法择吉／知识库／工具；含搜索（KySearchBar）与分类（KyFilterBar）。
// 「最近使用」按当前人物 UUID 分键；未选人物使用独立通用作用域。旧 v1 保留，不自动归属。

// MARK: - 工具清单数据（HomePageView 06 层共用）

enum ToolGroup: String, CaseIterable {
    case all = "全部"
    case paipan = "排盘"
    case calendar = "历法择吉"
    case knowledge = "知识库"
    case tools = "工具"
}

struct ToolItem: Identifiable {
    let id: String
    let title: String
    let desc: String
    let icon: String
    let color: Color
    let group: ToolGroup
}

enum RecentEntry: Identifiable {
    case person(Person)
    case tool(ToolItem)

    var id: String {
        switch self {
        case .person(let p):
            return "person:" + p.id.uuidString
        case .tool(let t):
            return t.id
        }
    }
}

// D01: storage is scoped by UUID, not display name or the legacy global list.
// Callers serialize mutations on the main actor. Tests use an isolated suite.
struct RecentToolHistory {
    let defaults: UserDefaults
    let knownToolIDs: Set<String>
    static let limit = 6

    static func key(ownerID: UUID?) -> String {
        if let ownerID = ownerID {
            return "recentTools.v2.person." + ownerID.uuidString.lowercased()
        }
        return "recentTools.v2.general"
    }

    private func normalized(_ entry: String, ownerID: UUID?) -> String? {
        if knownToolIDs.contains(entry) { return entry }
        guard entry.hasPrefix("person:"), let ownerID = ownerID,
              let id = UUID(uuidString: String(entry.dropFirst("person:".count))),
              id == ownerID else { return nil }
        return "person:" + id.uuidString
    }

    func entries(ownerID: UUID?) -> [String] {
        let stored = defaults.stringArray(forKey: Self.key(ownerID: ownerID)) ?? []
        var seen = Set<String>()
        return Array(stored.compactMap { normalized($0, ownerID: ownerID) }
            .filter { seen.insert($0).inserted }.prefix(Self.limit))
    }

    func record(_ entry: String, ownerID: UUID?) {
        guard let entry = normalized(entry, ownerID: ownerID) else { return }
        var list = entries(ownerID: ownerID)
        list.removeAll { $0 == entry }
        list.insert(entry, at: 0)
        defaults.set(Array(list.prefix(Self.limit)), forKey: Self.key(ownerID: ownerID))
    }

    enum BackupFailure: LocalizedError {
        case invalidHistory, conflictingHistory
        var errorDescription: String? {
            switch self {
            case .invalidHistory: return "最近使用记录格式或人物作用域无效；未自动修正或丢弃记录。"
            case .conflictingHistory: return "备份与本机最近使用记录冲突；已停止恢复，请分别保留两份备份后处理。"
            }
        }
    }

    private static func isHistoryKey(_ key: String) -> Bool {
        key == "recentTools.v1" || key.hasPrefix("recentTools.v2.")
    }

    // Snapshot raw values, including malformed local values, for exact transaction rollback.
    func backupSnapshot() -> [String: Any] {
        defaults.dictionaryRepresentation().filter { Self.isHistoryKey($0.key) }
    }

    func rollbackBackup(_ snapshot: [String: Any]) {
        for key in backupSnapshot().keys { defaults.removeObject(forKey: key) }
        for (key, value) in snapshot { defaults.set(value, forKey: key) }
    }

    private func validateBackup(_ payload: [String: [String]]) throws {
        for (key, entries) in payload {
            // Legacy entries have no trustworthy owner and remain opaque and unassigned.
            if key == "recentTools.v1" { continue }
            let owner: UUID?
            if key == Self.key(ownerID: nil) { owner = nil }
            else {
                let prefix = "recentTools.v2.person."
                guard key.hasPrefix(prefix),
                      let id = UUID(uuidString: String(key.dropFirst(prefix.count))),
                      Self.key(ownerID: id) == key else { throw BackupFailure.invalidHistory }
                owner = id
            }
            guard entries.count <= Self.limit, Set(entries).count == entries.count,
                  entries.allSatisfy({ normalized($0, ownerID: owner) == $0 }) else {
                throw BackupFailure.invalidHistory
            }
        }
    }

    func backupData() throws -> Data? {
        let snapshot = backupSnapshot()
        guard !snapshot.isEmpty else { return nil }
        guard let payload = snapshot as? [String: [String]] else { throw BackupFailure.invalidHistory }
        try validateBackup(payload)
        return try JSONEncoder().encode(payload)
    }

    func restoreBackup(_ data: Data) throws {
        let payload = try JSONDecoder().decode([String: [String]].self, from: data)
        try validateBackup(payload)
        // Validate all conflicts before the first mutation. Never overwrite either history.
        for (key, entries) in payload {
            if let local = defaults.object(forKey: key) {
                guard let localEntries = local as? [String], localEntries == entries else {
                    throw BackupFailure.conflictingHistory
                }
            }
        }
        for (key, entries) in payload { defaults.set(entries, forKey: key) }
    }

    func remove(personID: UUID) {
        defaults.removeObject(forKey: Self.key(ownerID: personID))
    }
}

struct AllToolsData {
    // v1 belongs to an unknown owner; retain it unchanged for legacy rollback.
    static let recentKey = "recentTools.v1"
    static let recentLimit = RecentToolHistory.limit

    static let allItems: [ToolItem] = [
        ToolItem(id: "learning", title: "白话使用指南", desc: "七大主题 · 操作步骤 · 术语解释", icon: "book.closed.fill", color: Ky.qingdai, group: .knowledge),
        ToolItem(id: "astro", title: "星命合参", desc: "八字 × 西洋星盘 · 双术印证", icon: "sparkles", color: Ky.gold, group: .paipan),
        ToolItem(id: "synastry", title: "合盘合婚", desc: "合婚四看 · 喜用互补", icon: "heart.circle.fill", color: Ky.cinnabar, group: .paipan),
        ToolItem(id: "wealth", title: "八字论财", desc: "财星 · 财库 · 财运大运", icon: "yensign.circle.fill", color: Ky.gold, group: .paipan),
        ToolItem(id: "ganzhi", title: "干支反查", desc: "由四柱反推公历生辰", icon: "magnifyingglass.circle.fill", color: Ky.qingdai, group: .paipan),
        ToolItem(id: "family", title: "全家盘", desc: "三人盘并置 · 合参裁决", icon: "person.3.fill", color: Ky.jade, group: .paipan),
        ToolItem(id: "sharecard", title: "合盘分享卡", desc: "双盘速览 · 总评一句 · 二维码", icon: "qrcode", color: Ky.qingdai, group: .paipan),
        ToolItem(id: "compare", title: "多盘对比", desc: "2–4 人并排比四柱", icon: "person.3.fill", color: Ky.jade, group: .paipan),
        ToolItem(id: "yearly", title: "逐年四查", desc: "大运流年 · 逐年直断", icon: "calendar", color: Ky.qingdai, group: .paipan),
        ToolItem(id: "interpret", title: "30 维详批", desc: "30 条详批 · 分类导航", icon: "doc.text.fill", color: Ky.gold, group: .paipan),
        ToolItem(id: "chartdepth", title: "深度图表", desc: "五行十神交互图 · 点一点定位干支", icon: "chart.bar.fill", color: Ky.qingdai, group: .paipan),
        ToolItem(id: "poster", title: "海报导出", desc: "宋纸青黛 · 1080 宽长图", icon: "photo.fill", color: Ky.qingdai, group: .paipan),
        ToolItem(id: "reportcenter", title: "报告中心", desc: "已生成命书与海报 · 按人物归档", icon: "archivebox.fill", color: Ky.qingdai, group: .paipan),
        ToolItem(id: "almanac", title: "万年历", desc: "公历农历 · 干支节气宜忌", icon: "calendar.day.timeline.left", color: Ky.qingdai, group: .calendar),
        ToolItem(id: "monthcal", title: "干支日历选日", desc: "按月翻日 · 干支速查", icon: "calendar", color: Ky.gold, group: .calendar),
        ToolItem(id: "zeji", title: "择吉", desc: "近 30 天择吉通参", icon: "sparkles", color: Ky.gold, group: .calendar),
        ToolItem(id: "yunqi", title: "五运六气", desc: "岁运 · 司天在泉主客气", icon: "aqi.medium", color: Ky.qingdai, group: .calendar),
        ToolItem(id: "chenggu", title: "称骨", desc: "四重称重 · 52 格歌诀", icon: "scalemass.fill", color: Ky.cinnabar, group: .calendar),
        ToolItem(id: "meihua", title: "六爻梅花", desc: "时间起卦 · 体用六亲", icon: "yinyang", color: Ky.qingdai, group: .calendar),
        ToolItem(id: "library", title: "五典断语库", desc: "100 条已核定类象 · 格局 · 调候", icon: "text.book.closed.fill", color: Ky.qingdai, group: .knowledge),
        ToolItem(id: "classics", title: "古籍检索", desc: "《滴天髓》歌诀 · 《子平真诠》全文", icon: "book.fill", color: Ky.jade, group: .knowledge),
        ToolItem(id: "academy", title: "学堂", desc: "图书馆 · 古籍 · 题库一页收拢", icon: "graduationcap.fill", color: Ky.qingdai, group: .knowledge),
        ToolItem(id: "quiz", title: "排盘口径自测", desc: "44 题口径自测 · 引擎现算复核", icon: "questionmark.circle.fill", color: Ky.gold, group: .knowledge),
        ToolItem(id: "blindtest", title: "盲测模式", desc: "BaziQA 555 题随机抽题 · 服务端判分", icon: "eye.slash.fill", color: Ky.qingdai, group: .knowledge),
        ToolItem(id: "celeb", title: "名人命例库", desc: "公开史料生辰 · 双盘即时对参", icon: "person.crop.rectangle.stack.fill", color: Ky.gold, group: .knowledge),
        ToolItem(id: "shahandbook", title: "风水知识与解煞手册", desc: "玄空八宅测法 · 17 类形煞分层化解", icon: "books.vertical.fill", color: Ky.cinnabar, group: .knowledge),
        ToolItem(id: "compass", title: "罗盘实测", desc: "磁北／真北 · 锁定带入堪舆", icon: "safari.fill", color: Ky.gold, group: .tools),
        ToolItem(id: "floorplan", title: "户型压盘", desc: "导入户型图 · 拖拽立极中宫", icon: "square.split.diagonal.2x2", color: Ky.qingdai, group: .tools),
        ToolItem(id: "ask", title: "AI 问答", desc: "只引引擎事实 · 附依据链", icon: "bubble.left.and.text.bubble.right.fill", color: Ky.jade, group: .tools),
        ToolItem(id: "lucky", title: "开运指南", desc: "幸运色卡 · 场景分级 · 收藏", icon: "wand.and.stars", color: Ky.gold, group: .tools),
        ToolItem(id: "annual", title: "年度报告", desc: "连续 12 个流年聚合 · 年度 verdict", icon: "calendar.badge.clock", color: Ky.gold, group: .tools),
        ToolItem(id: "accessory", title: "配饰库", desc: "配饰材质 · 来源与可信度", icon: "diamond.fill", color: Ky.jade, group: .knowledge),
        ToolItem(id: "forecast", title: "前瞻登记簿", desc: "起卦断语封存 · 到期回验", icon: "checkmark.seal.fill", color: Ky.jade, group: .tools),
        ToolItem(id: "backtest", title: "历史回测", desc: "前瞻验真汇总 · BaziQA 194/555", icon: "chart.bar.fill", color: Ky.jade, group: .tools),
        ToolItem(id: "backup", title: "备份恢复", desc: "人物与前瞻备份 · ZIP 导入恢复", icon: "archivebox.fill", color: Ky.qingdai, group: .tools),
        ToolItem(id: "caliber", title: "排盘口径设置", desc: "晚子时 · 紫微闰月 · 签名证书", icon: "slider.horizontal.3", color: Ky.qingdai, group: .tools),
        ToolItem(id: "workbench", title: "风水勘察", desc: "罗盘定盘 · 玄空八宅 · 案件", icon: "safari.fill", color: Ky.gold, group: .tools),
    ]

    static func filteredItems(query: String, groupIndex: Int) -> [ToolItem] {
        let groups: [ToolGroup] = [.all, .paipan, .calendar, .knowledge, .tools]
        let group = groups.indices.contains(groupIndex) ? groups[groupIndex] : .all
        let aliases = ["compass": "指南针 羅盤 luopan compass", "interpret": "八字 解盘 解讀 bazi",
                       "reportcenter": "PDF 报告 导出 分享", "learning": "帮助 入门 教程 说明 术语",
                       "floorplan": "立极 图纸 户型 fengshui", "workbench": "风水 堪舆 fengshui"]
        return allItems.filter { item in
            (group == .all || item.group == group) && SearchText.matches(query,
                in: [item.title, " ", item.desc, " ", (aliases[item.id] ?? "")].joined())
        }
    }

    static func item(for id: String) -> ToolItem? {
        allItems.first(where: { $0.id == id })
    }

    @MainActor
    private static func historyStore() -> RecentToolHistory {
        RecentToolHistory(defaults: .standard, knownToolIDs: Set(allItems.map(\.id)))
    }

    @MainActor
    static func recentBackupData() throws -> Data? { try historyStore().backupData() }
    @MainActor
    static func recentBackupSnapshot() -> [String: Any] { historyStore().backupSnapshot() }
    @MainActor
    static func rollbackRecentBackup(_ snapshot: [String: Any]) { historyStore().rollbackBackup(snapshot) }
    @MainActor
    static func restoreRecentBackup(_ data: Data) throws { try historyStore().restoreBackup(data) }

    /// The owner must be captured from the actual tool-navigation context.
    @MainActor
    static func recordRecent(tool id: String, ownerID: UUID?) {
        historyStore().record(id, ownerID: ownerID)
    }

    @MainActor
    static func recordRecent(person p: Person) {
        historyStore().record("person:" + p.id.uuidString, ownerID: p.id)
    }

    @MainActor
    static func removeRecent(personID: UUID) {
        historyStore().remove(personID: personID)
    }

    @MainActor
    static func recentEntries(people: [Person], ownerID: UUID?) -> [RecentEntry] {
        if let ownerID = ownerID, !people.contains(where: { $0.id == ownerID }) {
            return []
        }
        return historyStore().entries(ownerID: ownerID).compactMap { key in
            if key.hasPrefix("person:"),
               let id = UUID(uuidString: String(key.dropFirst("person:".count))),
               let person = people.first(where: { $0.id == id }) {
                return .person(person)
            }
            if let tool = item(for: key) { return .tool(tool) }
            return nil
        }
    }
}

// MARK: - 工具目标页（HomePageView 最近使用共用；风水勘察走切 Tab，不进此 switch）

@MainActor
@ViewBuilder
func toolDestination(for item: ToolItem, person: Person, chart: BaziChart) -> some View {
    switch item.id {
    case "learning":
        LearningCenterView()
    case "astro":
        AstroHomeView(person: person, chart: chart)
    case "synastry":
        SynastryView()
    case "wealth":
        WealthView()
    case "ganzhi":
        GanZhiLookupView()
    case "family":
        FamilyChartView()
    case "sharecard":
        SynastryShareCardView()
    case "compare":
        CompareView()
    case "yearly":
        YearByYearView(chart: chart, name: person.name)
    case "interpret":
        InterpretView(chart: chart, name: person.name, verificationOwnerID: "person:\(person.id.uuidString)")
    case "chartdepth":
        ChartDepthView(person: person, chart: chart)
    case "poster":
        BaziResultView(chart: chart, name: person.name, verificationOwnerID: "person:\(person.id.uuidString)")
    case "reportcenter":
        ReportCenterView()
    case "almanac":
        AlmanacView()
    case "monthcal":
        MonthCalendarTabView()
    case "zeji":
        ZejiView()
    case "yunqi":
        YunQiPageView()
    case "chenggu":
        ChengguView(person: person, chart: chart)
    case "meihua":
        MeihuaView()
    case "library":
        LibraryView()
    case "classics":
        ClassicsView()
    case "academy":
        AcademyView()
    case "quiz":
        QuizView()
    case "blindtest":
        BlindTestView()
    case "celeb":
        CelebView()
    case "shahandbook":
        ShaHandbookView()
    case "compass":
        CompassStandaloneView()
    case "floorplan":
        FloorPlanOverlayView()
    case "ask":
        AskView()
    case "lucky":
        LuckyGuideView(person: person, chart: chart)
    case "annual":
        AnnualReportView(chart: chart, name: person.name, initialYear: Calendar.current.component(.year, from: Date()))
    case "accessory":
        AccessoryListView()
    case "forecast":
        ForecastView()
    case "backtest":
        BacktestView()
    case "backup":
        BackupView()
    case "caliber":
        CaliberSettingsView()
    default:
        EmptyView()
    }
}

// MARK: - 全部工具页

struct AllToolsView: View {
    @EnvironmentObject var peopleStore: PeopleStore
    @Binding var selectedTab: Int
    // UI 2.1 第6批：搜索与分组跨启动保留（SceneStorage）
    @SceneStorage("allTools.query") private var query = ""
    @SceneStorage("allTools.selectedGroup") private var selectedGroup = 0

    private var groups: [ToolGroup] { [.all, .paipan, .calendar, .knowledge, .tools] }

    private func destination(for item: ToolItem) -> some View {
        ContextualToolDestination(item: item)
    }

    private var filterOptions: [(title: String, count: Int?)] {
        groups.map { (title: $0.rawValue, count: countFor($0)) }
    }

    private func countFor(_ group: ToolGroup) -> Int? {
        if group == .all { return AllToolsData.allItems.count }
        return AllToolsData.allItems.filter { $0.group == group }.count
    }

    private var filtered: [ToolItem] {
        AllToolsData.filteredItems(query: query, groupIndex: selectedGroup)
    }

    private var grouped: [(ToolGroup, [ToolItem])] {
        var order: [ToolGroup] = []
        var map: [ToolGroup: [ToolItem]] = [:]
        for item in filtered {
            if map[item.group] == nil { order.append(item.group) }
            map[item.group, default: []].append(item)
        }
        return order.map { ($0, map[$0, default: []]) }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: KanyuV6.Metric.spaceM) {
                KySearchBar(text: $query, placeholder: "搜索功能或用途，如：PDF、指南针、入门")
                KyFilterBar(options: filterOptions, selectedIndex: $selectedGroup)
                recentSection
                ForEach(grouped, id: \.0) { g in
                    KySectionTitle(title: g.0.rawValue, trailing: "共 \(g.1.count) 项")
                    VStack(spacing: KanyuV6.Metric.rowGap) {
                        ForEach(Array(g.1.enumerated()), id: \.element.id) { pair in
                            toolRow(pair.element).kyStagger(pair.offset)
                        }
                    }
                }
                if filtered.isEmpty {
                    KyEmptyState(icon: "magnifyingglass", title: "没有找到相关工具", message: "换个关键词试试，或切换上方的分类。",
                                 actionTitle: "清除搜索与分类",
                                 action: { query = ""; selectedGroup = 0 })
                }
            }
            .padding(.horizontal, KyV6.pageHorizontalMargin)
            .padding(.top, KanyuV6.Metric.spaceS)
            .padding(.bottom, 100)
        }
        .background(Ky.bg)
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("全部工具".scriptConverted)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Ky.bg, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
    }

    @ViewBuilder
    private var recentSection: some View {
        let recents = AllToolsData.recentEntries(people: peopleStore.people, ownerID: peopleStore.currentPerson?.id)
        if !recents.isEmpty {
            KySectionTitle(title: "最近使用", trailing: "最近打开的人物与工具")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: KanyuV6.Metric.rowGap) {
                    ForEach(recents) { entry in recentChip(entry) }
                }
            }
        }
    }

    @ViewBuilder
    private func recentChip(_ entry: RecentEntry) -> some View {
        switch entry {
        case .person(let p):
            NavigationLink { PersonDetailView(person: p, store: peopleStore) } label: {
                HStack(spacing: KanyuV6.Metric.spaceS) {
                    Text(p.name.isEmpty ? "命" : String(p.name.prefix(1)))
                        .font(.system(.subheadline, design: .serif).weight(.semibold))
                        .foregroundStyle(Ky.qingdai)
                    Text(p.name).font(.subheadline).fontWeight(.semibold).foregroundStyle(Ky.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, KanyuV6.Metric.rowGap)
                .frame(minHeight: KanyuV6.Metric.minimumHitTarget)
                .background(Ky.card)
                .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous)
                            .strokeBorder(Ky.line, lineWidth: KanyuV6.Metric.hairline)
                            .allowsHitTesting(false))
            }
            .buttonStyle(KyPressButtonStyle())
        case .tool(let item):
            if item.id == "workbench" {
                Button { selectedTab = 4 } label: {
                    chipLabel(item)
                }
                .buttonStyle(KyPressButtonStyle())
            } else {
                NavigationLink { destination(for: item) } label: {
                    chipLabel(item)
                }
                .buttonStyle(KyPressButtonStyle())
            }
        }
    }

    private func chipLabel(_ item: ToolItem) -> some View {
        HStack(spacing: KanyuV6.Metric.spaceS) {
            Image(systemName: item.icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(item.color)
                .accessibilityHidden(true)
            Text(item.title.scriptConverted)
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(Ky.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, KanyuV6.Metric.rowGap)
        .frame(minHeight: KanyuV6.Metric.minimumHitTarget)
        .background(Ky.card)
        .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous)
                    .strokeBorder(Ky.line, lineWidth: KanyuV6.Metric.hairline)
                    .allowsHitTesting(false))
    }

    @ViewBuilder
    private func toolRow(_ item: ToolItem) -> some View {
        if item.id == "workbench" {
            Button {
                AllToolsData.recordRecent(tool: item.id, ownerID: peopleStore.currentPerson?.id)
                selectedTab = 4
            } label: {
                rowLabel(item)
            }
            .buttonStyle(KyPressButtonStyle())
        } else {
            NavigationLink {
                destination(for: item)
            } label: {
                rowLabel(item)
            }
            .buttonStyle(KyPressButtonStyle())
            .simultaneousGesture(TapGesture().onEnded { _ in AllToolsData.recordRecent(tool: item.id, ownerID: peopleStore.currentPerson?.id) })
        }
    }

    private func rowLabel(_ item: ToolItem) -> some View {
        HStack(spacing: KanyuV6.Metric.rowGap) {
            Image(systemName: item.icon)
                .font(KanyuV6.Typography.iconTileGlyph)
                .foregroundStyle(item.color)
                .accessibilityHidden(true)
                .frame(width: KanyuV6.Metric.iconTile, height: KanyuV6.Metric.iconTile)
                .background(item.color.opacity(KanyuV6.Metric.tintFillOpacity))
                .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous)
                            .strokeBorder(item.color.opacity(KanyuV6.Metric.cardStrokeOpacity), lineWidth: KanyuV6.Metric.hairline)
                            .allowsHitTesting(false))
            VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceXS) {
                Text(item.title.scriptConverted)
                    .font(KanyuV6.Typography.rowTitle)
                    .foregroundStyle(Ky.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text(item.desc.scriptConverted)
                    .font(KanyuV6.Typography.rowDetail)
                    .foregroundStyle(Ky.sub)
                    .lineSpacing(KanyuV6.Typography.noteLineSpacing)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            Image(systemName: "chevron.right").font(KanyuV6.Typography.rowChevron).foregroundStyle(Ky.sub).accessibilityHidden(true)
        }
        .padding(.horizontal, KanyuV6.Metric.spaceM)
        .padding(.vertical, KanyuV6.Metric.rowGap)
        .frame(minHeight: KanyuV6.Metric.minimumHitTarget)
        .background(Ky.card)
        .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Metric.cardRadius, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: KanyuV6.Metric.cardRadius, style: .continuous)
                    .strokeBorder(Ky.line.opacity(0.9), lineWidth: KanyuV6.Metric.hairline)
                    .allowsHitTesting(false))
        .shadow(color: .black.opacity(KanyuV6.Metric.contactShadowOpacityLight),
                radius: KanyuV6.Metric.contactShadowRadius,
                y: KanyuV6.Metric.contactShadowY)
        .shadow(color: .black.opacity(KanyuV6.Metric.toolRowShadowOpacity),
                radius: KanyuV6.Metric.cardShadowRadius,
                y: KanyuV6.Metric.cardShadowY)
    }
}
