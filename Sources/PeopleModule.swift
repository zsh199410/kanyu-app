// 人物档案（P1，2026-10-30）：建一次，三术共用——八字盘面/解盘直接调人，
// 后续手相照片与风水案件关联同一人。数据只存本机 Documents/people.json，不出设备。
import SwiftUI
import UniformTypeIdentifiers

// 存储 schema 版本号（B-5，2026-11-02）：每份存档旁写 <名>.meta.json（含 schemaVersion 与条数），
// 导出包带 schemaVersion 字段；导入时带版本与无版本旧格式都接受（旧格式按 v0 计，字段只加不删）。
// v1 与 v0 的数据形状相同（只加了版本标记），故 v1 代码可直接读 v0 存档；将来改字段形状时按
// loadedSchemaVersion 分支做迁移，不得再靠“字段只加不删”硬扛。
enum StoreSchema {
    static let current = 1
    struct Meta: Codable { var schemaVersion: Int; var count: Int }
    static func metaURL(for fileURL: URL) -> URL {
        fileURL.deletingPathExtension().appendingPathExtension("meta.json")
    }
    static func writeMeta(for fileURL: URL, count: Int) {
        if let data = try? JSONEncoder().encode(Meta(schemaVersion: current, count: count)) {
            try? data.write(to: metaURL(for: fileURL), options: .atomic)
        }
    }
    static func readVersion(for fileURL: URL) -> Int {
        guard let data = try? Data(contentsOf: metaURL(for: fileURL)),
              let m = try? JSONDecoder().decode(Meta.self, from: data) else { return 0 }
        return m.schemaVersion
    }
}

struct PeopleExport: Codable { var schemaVersion: Int; var people: [Person] }

struct Person: Codable, Identifiable, Equatable, Hashable {
    var id: UUID = UUID()
    var name: String
    var relation: String = ""          // 关系备注：本人/丈夫/儿子/客户…
    var gender: String = "M"           // M/F
    var birthEpoch: Double             // 出生钟表时间（北京时间记录）
    var useLongitude: Bool = true
    var longitude: Double = 107.8
    var tags: String = ""              // 标签（逗号分隔，列表可搜可分组）
    var birthDate: Date { Date(timeIntervalSince1970: birthEpoch) }
}

@MainActor
final class PeopleStore: ObservableObject {
    // 全局唯一单例：人物档案只读一次盘（people.json），各页共用同一份内存数据；
    // 旧写法每页 @StateObject 新建一个 PeopleStore，各读各的盘、改完还不同步
    static let shared = PeopleStore()
    @Published var people: [Person] = []
    // UI 2.0 全局当前命主（单点穿透数据源）：显式选择存 UserDefaults 键 "currentPersonId"（UUID 字符串）；
    // @AppStorage 不能与 @Published 叠加，故用 didSet 同键持久化。PersonDetailView 内的局部 currentPerson 只是详情页 @State，不可复用。
    @Published var currentPersonId: Person.ID? {
        didSet {
            if let id = currentPersonId {
                UserDefaults.standard.set(id.uuidString, forKey: "currentPersonId")
            } else {
                UserDefaults.standard.removeObject(forKey: "currentPersonId")
            }
        }
    }
    /// 全局当前命主：显式选择 → relation 本人 → 首位 → nil（沿用各页既有回落约定）
    var currentPerson: Person? {
        if let id = currentPersonId, let p = people.first(where: { $0.id == id }) { return p }
        return people.first(where: { $0.relation == "本人" }) ?? people.first
    }
    func setCurrentPerson(_ p: Person?) { currentPersonId = p?.id }
    private(set) var loadedSchemaVersion = 0   // 读档时 meta 的版本（无 meta 的旧档为 0）；将来改形状时按此分支迁移
    private let storageURL: URL?
    private var fileURL: URL {
        storageURL ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("people.json")
    }
    init(storageURL: URL? = nil) {
        self.storageURL = storageURL
        load()
        // Injected storage is an independent store; never attach the device's
        // selected profile to a synthetic or separately managed data file.
        if storageURL == nil, let s = UserDefaults.standard.string(forKey: "currentPersonId"),
           let id = UUID(uuidString: s),
           people.contains(where: { $0.id == id }) {
            currentPersonId = id
        }
    }
    func load() {
        loadedSchemaVersion = StoreSchema.readVersion(for: fileURL)
        guard let data = try? Data(contentsOf: fileURL) else { return }
        if let list = try? JSONDecoder().decode([Person].self, from: data) { people = list }
        else { // 解码失败：先把坏档备份保全，绝不静默当空数据（备份文件勿删，交助手处理）
            // 原子覆盖：旧 corrupt.json 已存在时 copyItem 会失败、最新坏档保不住
            let corruptURL = fileURL.deletingPathExtension().appendingPathExtension("corrupt.json")
            try? data.write(to: corruptURL, options: .atomic)
            DataProtection.applyComplete(to: corruptURL)  // 坏档含全部人物生辰，保护级别与主存档一致
        }
    }
    func save() { _ = persistPeople() }

    private func persistPeople() -> Bool {
        do {
            try persistPeopleThrowing()
            return true
        } catch {
            AppErrorCenter.shared.report("人物档案保存失败，刚才的改动可能没存入：请重试，仍失败请先导出备份再联系助手。")
            return false
        }
    }
    private func persistPeopleThrowing() throws {
        let data = try JSONEncoder().encode(people)
        try data.write(to: fileURL, options: .atomic)
        DataProtection.applyComplete(to: fileURL)
        StoreSchema.writeMeta(for: fileURL, count: people.count)
    }
    func upsert(_ p: Person) {
        if let i = people.firstIndex(where: { $0.id == p.id }) { people[i] = p } else { people.append(p) }
        save()
    }
    func remove(_ p: Person) {
        let original = people
        people.removeAll { $0.id == p.id }
        // Commit the selection and history changes only after durable deletion.
        guard persistPeople() else {
            people = original
            return
        }
        if currentPersonId == p.id { currentPersonId = nil }
        AllToolsData.removeRecent(personID: p.id)
        if storageURL == nil { LocalAskController.shared.personRemoved(p.id) }
    }
    func exportData() -> Data {
        (try? JSONEncoder().encode(PeopleExport(schemaVersion: StoreSchema.current, people: people))) ?? Data()
    }
    enum ImportFailure: LocalizedError {
        case conflictingUUID
        var errorDescription: String? {
            "同一 UUID 存在不同内容；请保留原导入文件并核对冲突，勿按姓名猜测归属"
        }
    }

    /// Preflight the entire batch before changing memory or disk. UUID equality
    /// is case independent; names are never used to infer ownership.
    static func mergedImport(existing: [Person], incoming: [Person]) throws -> [Person] {
        var byID: [UUID: Person] = [:]
        for person in existing {
            if let prior = byID[person.id], prior != person { throw ImportFailure.conflictingUUID }
            byID[person.id] = person
        }
        var staged = existing
        for person in incoming {
            if let prior = byID[person.id] {
                guard prior == person else { throw ImportFailure.conflictingUUID }
            } else {
                byID[person.id] = person
                staged.append(person)
            }
        }
        return staged
    }

    @discardableResult
    func importData(_ data: Data) -> Int {
        do {
            return try importDataChecked(data)
        } catch {
            AppErrorCenter.shared.report("人物导入已停止：\(error.localizedDescription)。本机档案未改动。")
            return 0
        }
    }

    /// Throwing entry point lets a surrounding backup transaction roll back
    /// all stores instead of treating a rejected import as a successful no-op.
    @discardableResult
    func importDataChecked(_ data: Data) throws -> Int {
        let list: [Person]
        if let wrapped = try? JSONDecoder().decode(PeopleExport.self, from: data) { list = wrapped.people }
        else { list = try JSONDecoder().decode([Person].self, from: data) }
        let original = people
        let staged = try Self.mergedImport(existing: original, incoming: list)
        let added = staged.count - original.count
        guard added > 0 else { return 0 }
        people = staged
        do {
            try persistPeopleThrowing()
        } catch {
            people = original
            throw error
        }
        return added
    }

}

struct PeopleView: View {
    @EnvironmentObject var store: PeopleStore
    @State private var editing: Person?
    @State private var showingNew = false
    @State private var exportCache: URL?
    // UI 2.1 第6批：删除人物须确认（出生时间是唯一输入，无自动备份）
    @State private var pendingDeletePerson: Person? = nil
    @State private var showDeleteConfirm = false
    // 静态单例：人物列表逐行不再每行新建 DateFormatter
    private static let fmt: DateFormatter = {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd HH:mm"
        f.timeZone = TimeZone(secondsFromGMT: 8 * 3600); return f
    }()
    // UI 2.1 第6批：搜索跨启动保留（SceneStorage）
    @SceneStorage("people.query") private var query = ""
    @State private var importing = false
    @State private var importNote = ""
    private var filtered: [Person] {
        if query.isEmpty { return store.people }
        return store.people.filter { $0.name.contains(query) || $0.relation.contains(query) || $0.tags.contains(query) }
    }
    // 搜索建议：已有关系与标签去重（保序、上限 8），点选即填入搜索词；
    // 与当前词相同的不再建议，筛选口径不变
    private var searchSuggestions: [String] {
        var seen: [String] = []
        for p in store.people {
            let tags = p.tags.components(separatedBy: CharacterSet(charactersIn: ",，、;； "))
            for candidate in [p.relation] + tags {
                let value = candidate.trimmingCharacters(in: .whitespaces)
                guard !value.isEmpty, value != query, !seen.contains(value),
                      query.isEmpty || value.contains(query) else { continue }
                seen.append(value)
            }
        }
        return Array(seen.prefix(8))
    }
    private var groups: [(String, [Person])] {
        var order: [String] = []; var map: [String: [Person]] = [:]
        for p in filtered {
            let g = p.relation.isEmpty ? "未分组" : p.relation
            if map[g] == nil { order.append(g) }
            map[g, default: []].append(p)
        }
        return order.map { ($0, map[$0]!) }
    }
    var body: some View {
        List {
            if store.people.isEmpty {
                KyEmptyState(icon: "person.crop.circle.badge.plus", title: "还没有人物", message: "把家里人先建上：建一次，八字盘面、解盘直接调人，不用每次重输生日。")
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: KanyuV6.Metric.spaceS, leading: KanyuV6.Metric.pageInset, bottom: KanyuV6.Metric.spaceS, trailing: KanyuV6.Metric.pageInset))
            }
            if !importNote.isEmpty {
                Text(importNote.scriptConverted).font(.caption).foregroundStyle(Ky.jade)
            }
            if !store.people.isEmpty && filtered.isEmpty {
                KyEmptyState(icon: "magnifyingglass", title: "没有找到人物", message: "换个姓名、关系或标签试试，或清除搜索查看全部人物。",
                             actionTitle: "清除搜索", action: { query = "" })
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: KanyuV6.Metric.spaceS, leading: KanyuV6.Metric.pageInset, bottom: KanyuV6.Metric.spaceS, trailing: KanyuV6.Metric.pageInset))
            }
            ForEach(groups, id: \.0) { g in
                Section(header: Text(g.0).font(KanyuV6.Typography.listSectionHeader).foregroundStyle(Ky.sub).textCase(nil)) {
                    ForEach(g.1) { p in personRow(p) }
                }
            }
        }
        .searchable(text: $query, prompt: Text("搜姓名、关系或标签".scriptConverted))
        .searchSuggestions {
            ForEach(searchSuggestions, id: \.self) { suggestion in
                Text(suggestion.scriptConverted).searchCompletion(suggestion)
            }
        }
        // 人物增删改/导入后旧导出文件作废，分享前须重新生成
        .onChange(of: store.people) { _, _ in exportCache = nil }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("人物档案".scriptConverted)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Ky.bg, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .scrollContentBackground(.hidden)
        .listRowSeparatorTint(Ky.line)
        .environment(\.defaultMinListRowHeight, KanyuV6.Metric.listRowMinHeight)
        .background(Ky.bg)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                HStack(spacing: KanyuV6.Metric.toolbarGroupGap) {
                    NavigationLink { BackupView() } label: { Image(systemName: "archivebox").font(.system(size: KanyuV6.Metric.shareIconSize, weight: .semibold)).foregroundStyle(Ky.qingdai) }.accessibilityLabel("数据备份与恢复".scriptConverted).accessibilityShowsLargeContentViewer()
                    Menu {
                        if let u = exportCache {
                            ShareLink(item: u) { Label("导出命例（JSON）".scriptConverted, systemImage: "square.and.arrow.up") }
                        } else {
                            Button { if let u = exportURL() { exportCache = u } else { importNote = "导出失败：无法写入临时文件，请重试。"; KyV6.failure(importNote.scriptConverted) } } label: { Label("导出命例（JSON）".scriptConverted, systemImage: "square.and.arrow.up") }
                        }
                        Button { importing = true } label: { Label("导入命例".scriptConverted, systemImage: "square.and.arrow.down") }
                    } label: { Image(systemName: "arrow.up.arrow.down").font(.system(size: KanyuV6.Metric.shareIconSize, weight: .semibold)).foregroundStyle(Ky.qingdai) }.accessibilityLabel("导入导出菜单".scriptConverted).accessibilityShowsLargeContentViewer()
                    Button { showingNew = true } label: { Image(systemName: "plus").font(.system(size: KanyuV6.Metric.shareIconSize, weight: .semibold)).foregroundStyle(Ky.qingdai) }.accessibilityLabel("新增人物".scriptConverted).accessibilityShowsLargeContentViewer()
                }
            }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { r in
            guard case .success(let url) = r else {
                importNote = "没导入：无法打开所选文件，请重新选择命例 JSON。"
                return
            }
            // 作用域 defer 释放：读文件失败也不漏；未获作用域仍尝试读（与备份导入同式）
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            if let data = try? Data(contentsOf: url) {
                let n = store.importData(data)
                importNote = n > 0 ? "已导入 \(n) 位（同 ID 自动跳过）" : "没导入：文件格式不对或全是已有命例"
            } else {
                importNote = "没导入：无法打开所选文件，请重新选择命例 JSON。"
            }
        }
        .sheet(isPresented: $showingNew) {
            PersonFormView(store: store, person: Person(name: "", birthEpoch: Date().timeIntervalSince1970), onSaved: { showingNew = false })
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(KanyuV6.Metric.cardRadius)
            .presentationBackground(Ky.bg)
        }
        .sheet(item: $editing) { p in PersonFormView(store: store, person: p, onSaved: { editing = nil }).presentationDragIndicator(.visible).presentationCornerRadius(KanyuV6.Metric.cardRadius).presentationBackground(Ky.bg) }
        .confirmationDialog("删除人物？".scriptConverted, isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("删除".scriptConverted, role: .destructive) {
                KyV6.warning()
                if let p = pendingDeletePerson { store.remove(p) }
                pendingDeletePerson = nil
            }
            Button("取消".scriptConverted, role: .cancel) { pendingDeletePerson = nil }
        } message: {
            if let p = pendingDeletePerson {
                Text("将删除「\(p.name)」的人物档案，出生时间只能凭记忆重建；恢复只依赖手动导出的备份包。".scriptConverted)
            }
        }
    }
    private func exportURL() -> URL? {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("people-export.json")
        let data = store.exportData()
        guard !data.isEmpty else { return nil }
        do { try data.write(to: url, options: .atomic); return url } catch { return nil }
    }
    private func personRow(_ p: Person) -> some View {
        NavigationLink { PersonDetailView(person: p, store: store) } label: {
            HStack(spacing: KanyuV6.Metric.rowGap) {
                Text(String(p.name.prefix(1)))
                    .font(.system(size: 16, weight: .bold, design: .serif))
                    .foregroundStyle(Ky.qingdai)
                    .frame(width: KanyuV6.Metric.iconTile, height: KanyuV6.Metric.iconTile)
                    .background(Ky.qingdai.opacity(0.14))
                    .clipShape(Circle())
                    .overlay(Circle().strokeBorder(Ky.qingdai.opacity(0.35),
                                                   lineWidth: KanyuV6.Metric.hairline)
                                .allowsHitTesting(false))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceXS) {
                HStack(spacing: KanyuV6.Metric.spaceS) {
                    Text(p.name).font(.system(.headline, design: .serif)).foregroundStyle(Ky.ink)
                    Text(p.gender == "M" ? "男" : "女").font(.caption2).foregroundStyle(Ky.sub)
                    if !p.tags.isEmpty {
                        Text(p.tags).font(.caption2).foregroundStyle(Ky.jade).lineLimit(1).minimumScaleFactor(KanyuV6.Metric.minimumScaleFactor)
                    }
                }
                Text(Self.fmt.string(from: p.birthDate) + (p.useLongitude ? " · 经度 \(String(format: "%.1f°", p.longitude))" : " · 钟表时间".scriptConverted))
                    .font(.caption).foregroundStyle(Ky.sub)
                }
            }
        }
        // 长按菜单与滑动操作同集：编辑/删除不必先滑开才找得到，删除仍走同一确认框
        .contextMenu {
            Button { editing = p } label: { Label("编辑".scriptConverted, systemImage: "pencil") }
            Button(role: .destructive) {
                pendingDeletePerson = p
                showDeleteConfirm = true
            } label: { Label("删除".scriptConverted, systemImage: "trash") }
        }
        .swipeActions(edge: .trailing) {
            Button(role: .destructive) {
                pendingDeletePerson = p
                showDeleteConfirm = true
            } label: { Label("删除".scriptConverted, systemImage: "trash") }
            .tint(Ky.cinnabar)
            Button { editing = p } label: { Label("编辑".scriptConverted, systemImage: "pencil") }
            .tint(Ky.qingdai)
        }
    }
}

struct PersonFormView: View {
    @ObservedObject var store: PeopleStore
    @State var person: Person
    @State private var birth: Date
    @State private var longitudeText: String
    @Environment(\.dismiss) private var dismiss
    var onSaved: (() -> Void)? = nil
    private let initialPerson: Person
    init(store: PeopleStore, person: Person, onSaved: (() -> Void)? = nil) {
        self.store = store
        self.initialPerson = person
        self.onSaved = onSaved
        _person = State(initialValue: person)
        _birth = State(initialValue: person.birthDate)
        _longitudeText = State(initialValue: String(format: "%.1f", person.longitude))
    }
    /// 新建还是编辑：以 id 是否已在档案库为准，标题不再随姓名输入翻转
    private var isNew: Bool { !store.people.contains(where: { $0.id == person.id }) }
    /// 改过未保存时禁下滑关闭，防误滑丢稿；未改可正常下滑，取消/保存不受影响
    private var isDirty: Bool {
        person != initialPerson || birth != initialPerson.birthDate
            || longitudeText != String(format: "%.1f", initialPerson.longitude)
    }
    var body: some View {
        NavigationStack {
            Form {
                TextField("姓名", text: $person.name).submitLabel(.done).autocorrectionDisabled().textContentType(.name)
                if person.name.trimmingCharacters(in: .whitespaces).isEmpty {
                    Text("姓名必填，填好后右上角「保存」才可用。".scriptConverted)
                        .font(.caption).foregroundStyle(Ky.cinnabar)
                }
                if person.useLongitude, Double(longitudeText) == nil {
                    Text("经度不是数字，保存时会保留原经度；请改成如 107.8。".scriptConverted)
                        .font(.caption).foregroundStyle(Ky.cinnabar)
                }
                TextField("关系（本人/丈夫/儿子/客户…，可空）".scriptConverted, text: $person.relation).submitLabel(.done).autocorrectionDisabled()
                TextField("标签（逗号分隔，可搜）".scriptConverted, text: $person.tags).submitLabel(.done).autocorrectionDisabled().textInputAutocapitalization(.never)
                Picker("性别".scriptConverted, selection: $person.gender) { Text("男").tag("M"); Text("女").tag("F") }
                    .pickerStyle(.segmented).tint(Ky.qingdai)
                    .sensoryFeedback(.selection, trigger: person.gender)
                Section {
                    BirthInputView(clock: $birth, useLongitude: $person.useLongitude, longitudeText: $longitudeText)
                }
            }
            .navigationTitle(isNew ? "新建人物".scriptConverted : "编辑人物".scriptConverted)
            .listRowSeparatorTint(Ky.line)
            .environment(\.defaultMinListRowHeight, KanyuV6.Metric.listRowMinHeight)
        .scrollDismissesKeyboard(.interactively)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Ky.bg, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .scrollContentBackground(.hidden)
            .background(Ky.bg)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消".scriptConverted) { dismiss() }.foregroundStyle(Ky.qingdai) }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存".scriptConverted) {
                        var p = person
                        p.birthEpoch = birth.timeIntervalSince1970
                        p.longitude = Double(longitudeText) ?? p.longitude
                        store.upsert(p)
                        KyV6.success("人物档案已保存".scriptConverted)
                        onSaved?()
                        dismiss()
                    }.foregroundStyle(Ky.qingdai).fontWeight(.semibold).disabled(person.name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .interactiveDismissDisabled(isDirty)
        }
    }
}

struct PersonDetailView: View {
    let person: Person
    @ObservedObject var store: PeopleStore
    @StateObject private var palmStore = PalmRecordStore()
    @StateObject private var forecastStore = ForecastStore()
    @State private var currentPerson: Person?
    @State private var sectionTab: Int = 0   // 0: 合参总览与八字  1: 紫微命盘  2: 30条详批  3: 逐年直断
    @State private var pdfURL: URL?
    @State private var generatingPDF = false

    private var activePerson: Person { currentPerson ?? person }

    var body: some View {
        let p = activePerson
        let ch = BaziEngine.cachedPaipan(clock: p.birthDate, gender: p.gender,
                                   longitude: p.useLongitude ? p.longitude : nil)
        let zw = ZiweiEngine.cachedChart(clock: p.birthDate, gender: p.gender,
                                   longitude: p.useLongitude ? p.longitude : nil)
        ScrollView {
            LazyVStack(alignment: .leading, spacing: KanyuV6.Metric.spaceM) {
                overviewCard(person: p, chart: ch, ziwei: zw)
                NavigationLink {
                    AstroHomeView(person: p, chart: ch)
                } label: {
                    HStack {
                        Image(systemName: "sparkles")
                            .foregroundStyle(Ky.gold)
                            .accessibilityHidden(true)
                        Text("查看星命合参（东西双模本命盘） ›".scriptConverted)
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(Ky.ink)
                        Spacer()
                        Text("太阳 · 月亮 · 上升".scriptConverted)
                            .font(.caption2)
                            .foregroundStyle(Ky.sub)
                    }
                    .padding(.horizontal, KanyuV6.Metric.cardInset).padding(.vertical, KanyuV6.Metric.rowGap)
                    .background(Ky.card)
                    .overlay(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous).strokeBorder(Ky.gold.opacity(0.4), lineWidth: KanyuV6.Metric.hairline))
                    .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous))
                }
                .buttonStyle(.plain)
                actionToolbar(person: p, chart: ch, ziwei: zw)
                // P3：报告中心入口——命书与海报一经生成即落盘，中心按磁盘文件只读列出，无需另记，故生成后自动进历史
                NavigationLink {
                    ReportCenterView(person: p)
                } label: {
                    HStack {
                        Image(systemName: "doc.text.fill")
                            .foregroundStyle(Ky.qingdai)
                            .accessibilityHidden(true)
                        Text("我的命书／报告中心 ›".scriptConverted)
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(Ky.ink)
                        Spacer()
                        Text(pdfURL == nil ? "生成后自动归档".scriptConverted : "已生成 · 可查看历史".scriptConverted)
                            .font(.caption2)
                            .foregroundStyle(Ky.sub)
                    }
                    .padding(.horizontal, KanyuV6.Metric.cardInset).padding(.vertical, KanyuV6.Metric.rowGap)
                    .background(Ky.card)
                    .overlay(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous).strokeBorder(Ky.line, lineWidth: KanyuV6.Metric.hairline))
                    .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous))
                }
                .buttonStyle(.plain)
                CrossCheckCard(bazi: ch, ziwei: zw)

                // 四合一分段控制器（无需反复进出子页面，一页切换八字、紫微、30条详批、逐年）
                Picker("合参视图".scriptConverted, selection: $sectionTab) {
                    Text("八字命盘".scriptConverted).tag(0)
                    Text("紫微斗数".scriptConverted).tag(1)
                    Text("30条详批".scriptConverted).tag(2)
                    Text("逐年四查".scriptConverted).tag(3)
                }
                .pickerStyle(.segmented).tint(Ky.qingdai)
                .sensoryFeedback(.selection, trigger: sectionTab)

                switch sectionTab {
                case 0:
                    BaziResultView(chart: ch, name: p.name, verificationOwnerID: "person:\(p.id.uuidString)")
                case 1:
                    ZiweiBoardView(chart: zw, name: p.name)
                    ZiweiYearView(chart: zw)
                    ZiweiReadingView(chart: zw)
                case 2:
                    inlineInterpretSection(chart: ch)
                default:
                    inlineYearlySection(chart: ch)
                }
            }.padding(KanyuV6.Metric.pageInset).padding(.bottom, 100)
        }
        .background(Ky.bg)
        .navigationTitle(p.name.isEmpty ? "命主详情".scriptConverted : p.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Ky.bg, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        // 命书生成防自动锁屏，生成结束或离页即恢复
        .onChange(of: generatingPDF) { _, active in UIApplication.shared.isIdleTimerDisabled = active }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        .toolbar {
            if store.people.count > 1 {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        ForEach(store.people) { candidate in
                            Button {
                                currentPerson = candidate
                                pdfURL = nil
                            } label: {
                                HStack {
                                    Text("\(candidate.name)（\(candidate.gender == "M" ? "男" : "女")）")
                                        .accessibilityAddTraits(candidate.id == p.id ? .isSelected : [])
                                    if candidate.id == p.id { Image(systemName: "checkmark").foregroundStyle(Ky.qingdai).accessibilityHidden(true) }
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: KanyuV6.Metric.spaceXS) {
                            Image(systemName: "arrow.left.arrow.right.circle").accessibilityHidden(true)
                            Text("换人".scriptConverted)
                        }
                        .font(.caption).fontWeight(.semibold).foregroundStyle(Ky.qingdai)
                    }
                    .accessibilityLabel("切换档案人物".scriptConverted)
                }
            }
        }
    }

    private func actionToolbar(person p: Person, chart ch: BaziChart, ziwei zw: ZiweiChart) -> some View {
        HStack(spacing: KanyuV6.Metric.rowGap) {
            if let url = pdfURL {
                ShareLink(item: url) {
                    HStack(spacing: KanyuV6.Metric.spaceS) {
                        Image(systemName: "doc.richtext.fill").foregroundStyle(Ky.cinnabar).accessibilityHidden(true)
                        Text("分享命书文件".scriptConverted).font(.caption).fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity, minHeight: KanyuV6.Metric.minimumHitTarget).padding(.vertical, KanyuV6.Metric.shareButtonPaddingV)
                    .background(Ky.card).clipShape(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous).strokeBorder(Ky.line, lineWidth: KanyuV6.Metric.hairline))
                }.buttonStyle(KyPressButtonStyle()).foregroundStyle(Ky.ink)
            } else {
                Button {
                    generatingPDF = true
                    let target = p
                    DispatchQueue.global(qos: .userInitiated).async {
                        let u = ReportBuilder.makePDF(for: target)
                        DispatchQueue.main.async {
                            // 生成途中换了人：旧命书不挂到新人页下
                            if activePerson.id == target.id { pdfURL = u }
                            generatingPDF = false
                        }
                    }
                } label: {
                    HStack(spacing: KanyuV6.Metric.spaceS) {
                        if generatingPDF {
                            ProgressView().controlSize(.small).tint(Ky.qingdai).accessibilityHidden(true)
                        } else {
                            Image(systemName: "doc.badge.gearshape").foregroundStyle(Ky.qingdai).accessibilityHidden(true)
                        }
                        Text(generatingPDF ? "生成文件中…".scriptConverted : "生成命书文件".scriptConverted).font(.caption).fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, KanyuV6.Metric.rowGap)
                    .background(Ky.card).clipShape(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous).strokeBorder(Ky.line, lineWidth: KanyuV6.Metric.hairline))
                }.buttonStyle(.plain).foregroundStyle(Ky.ink).disabled(generatingPDF)
            }

            ShareLink(item: aiPrompt(person: p, chart: ch, ziwei: zw)) {
                HStack(spacing: KanyuV6.Metric.spaceS) {
                    Image(systemName: "sparkles").foregroundStyle(Ky.gold).accessibilityHidden(true)
                    Text("导出 AI 解读提示词".scriptConverted).font(.caption).fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity, minHeight: KanyuV6.Metric.minimumHitTarget).padding(.vertical, KanyuV6.Metric.shareButtonPaddingV)
                .background(Ky.card).clipShape(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous).strokeBorder(Ky.line, lineWidth: KanyuV6.Metric.hairline))
            }.buttonStyle(KyPressButtonStyle()).foregroundStyle(Ky.ink)
        }
    }

    // 三术合参总览：八字/紫微/手相面相/前瞻四路对齐
    private func overviewCard(person p: Person, chart ch: BaziChart, ziwei zw: ZiweiChart) -> some View {
        let now = Calendar.current.component(.year, from: Date())
        let yr = YearEngine.report(chart: ch, year: now)
        let di = YearEngine.dayunIndex(chart: ch, year: now)
        let ming = zw.palaces[zw.mingGong]
        let birthYear = Calendar.current.component(.year, from: p.birthDate)
        let age = now - birthYear + 1
        let curPalace = zw.palaces.first { ($0.decadal.first ?? 0) <= age && age <= ($0.decadal.last ?? 0) }
        let palms = palmStore.records(for: p.name)
        let fcs = forecastStore.entries.filter { $0.personName == p.name }
        return VStack(alignment: .leading, spacing: KanyuV6.Metric.rowGap) {
            HStack {
                KySectionTitle(title: "三术合参总览", trailing: "\(p.gender == "M" ? "乾造" : "坤造") · 日主\(ch.rizhu)")
                if !p.relation.isEmpty {
                    KyBadge(text: p.relation, color: Ky.qingdai)
                }
            }
            ovRow("子平八字", "四柱 \(ch.pillars.joined(separator: " "))；现行\(di.map { ch.dayunGanZhi[$0] } ?? "童限")运；\(now)年［\(yr.level)］——\(yr.lines.first ?? "")")
            ovRow("天纪紫微", "命宫坐\(ming.majors.isEmpty ? "无主星（借对宫）" : ming.majors.map { $0.star }.joined(separator: "、"))（\(zw.juName)）；当前大限走\(curPalace?.name ?? "—")")
            ovRow("手相面相", palms.isEmpty ? "暂未归档（可在首页『手相面相』测量后按姓名保存）"
                        : palms.prefix(2).map { "\($0.kind)：\($0.summary)" }.joined(separator: "；"))
            ovRow("前瞻账本", fcs.isEmpty ? "暂无封存断语"
                        : fcs.prefix(3).map { "\($0.targetYear)年［\($0.status)］\($0.text)" }.joined(separator: "；"))
            Text("合参分工纪律：阶段大象看紫微大限、应期年份与六亲细推以八字逐年消歧；两术冲突时按分工取主断。".scriptConverted)
                .font(.caption2).foregroundStyle(Ky.sub)
        }
        .kyCard()
    }

    private func ovRow(_ label: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: KanyuV6.Metric.spaceS) {
            KyBadge(text: label, color: Ky.qingdai)
                .frame(width: 68, alignment: .leading)
            Text(text).font(.caption).foregroundStyle(Ky.ink).lineSpacing(KanyuV6.Typography.captionLineSpacing)
        }
    }

    private func inlineInterpretSection(chart ch: BaziChart) -> some View {
        let items = InterpretEngine.interpret(chart: ch)
        return VStack(alignment: .leading, spacing: KanyuV6.Metric.rowGap) {
            ForEach(items.indices, id: \.self) { i in
                VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceS) {
                    HStack {
                        Text("\(i + 1). \(items[i].title)".scriptConverted)
                            .font(.system(.subheadline, design: .serif)).fontWeight(.bold).foregroundStyle(Ky.ink)
                        Spacer()
                    }
                    EvidenceChainView(conclusion: items[i].conclusion, links: items[i].links)
                }.kyCard()
            }
        }
    }

    private func inlineYearlySection(chart ch: BaziChart) -> some View {
        let now = Calendar.current.component(.year, from: Date())
        let di = YearEngine.dayunIndex(chart: ch, year: now) ?? 0
        let start = ch.dayunStartYear(di)
        return VStack(alignment: .leading, spacing: KanyuV6.Metric.rowGap) {
            ForEach(start...(start + 9), id: \.self) { y in
                let r = YearEngine.report(chart: ch, year: y)
                VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceS) {
                    HStack {
                        Text("\(String(y)) · \(r.gz)年")
                            .font(.system(.headline, design: .serif)).fontWeight(.bold).foregroundStyle(Ky.ink)
                        if y == now { KyBadge(text: "今年", color: Ky.qingdai, filled: true) }
                        Spacer()
                        KyBadge(text: r.level, color: r.level == "关口级" ? Ky.cinnabar : Ky.gold)
                    }
                    ForEach(r.lines, id: \.self) { ln in
                        Text(ln.scriptConverted).font(.callout).foregroundStyle(Ky.ink)
                    }
                }.kyCard()
            }
        }
    }
}

// MARK: - AI 解读提示词
extension PersonDetailView {
    func aiPrompt(chart ch: BaziChart, ziwei zw: ZiweiChart) -> String {
        aiPrompt(person: activePerson, chart: ch, ziwei: zw)
    }
    func aiPrompt(person p: Person, chart ch: BaziChart, ziwei zw: ZiweiChart) -> String {
        let ming = zw.palaces[zw.mingGong]
        let wx = zip(["木", "火", "土", "金", "水"], ch.wuxingPercents).map { "\($0.0)\(Int($0.1))%" }.joined(separator: " ")
        return """
        你是一位严谨的子平命理师。请依据以下已校准的盘面（真太阳时排盘）解读，每条结论给出盘面依据，不说套话：
        命主：\(p.name)（\(p.gender == "M" ? "男" : "女")）
        四柱：\(ch.yearPillar) \(ch.monthPillar) \(ch.dayPillar) \(ch.timePillar)，日主\(ch.rizhu)，旬空\(ch.xunKong)
        十神：\(ch.stemShiShen.joined(separator: " "))
        五行：\(wx)
        人元司令：\(ch.siliText)；胎元\(ch.taiYuan)，命宫\(ch.mingGong)，身宫\(ch.shenGong)
        大运（\(ch.qiyunDirection)，\(ch.qiyunDate)起运）：\(ch.dayunGanZhi.joined(separator: " "))
        紫微：命宫\(ming.name)（\(ming.stem)\(ZiweiCore.DZ[ming.branch])），主星\(ming.majors.map { $0.star }.joined(separator: "、"))，\(zw.juName)
        请依次谈：格局与喜忌、事业形态、财运形态、婚姻、健康倾向、当前大运与近三年流年要点。
        """
    }
}
