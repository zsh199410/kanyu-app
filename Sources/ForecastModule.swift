// 前瞻登记（独门，2026-10-30）：断语先落盘冻结、到期回验——同类 App 无此功能。
// 与八字线《前瞻断语登记簿》同规矩：原文不许改，只许到期标状态（待验/命中/部分/未中）。
import SwiftUI

struct ForecastExport: Codable { var schemaVersion: Int; var entries: [ForecastEntry] }

struct ForecastEntry: Codable, Identifiable {
    var id: UUID = UUID()
    var personName: String
    var text: String
    var targetYear: Int
    var status: String = "待验"   // 待验/命中/部分/未中
    var createdEpoch: Double = Date().timeIntervalSince1970
}

@MainActor
final class ForecastStore: ObservableObject {
    @Published var entries: [ForecastEntry] = []
    private var fileURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("forecasts.json")
    }
    init() {
        if let data = try? Data(contentsOf: fileURL) {
            if let list = try? JSONDecoder().decode([ForecastEntry].self, from: data) { entries = list }
            // 原子覆盖：旧 corrupt.json 已存在时 copyItem 会失败、最新坏档保不住
            else {
                let corruptURL = fileURL.deletingPathExtension().appendingPathExtension("corrupt.json")
                try? data.write(to: corruptURL, options: .atomic)
                DataProtection.applyComplete(to: corruptURL)  // 坏档含全部前瞻登记，保护级别与主存档一致
            }
        }
    }
    func save() {
        do {
            let data = try JSONEncoder().encode(entries)
            try data.write(to: fileURL, options: .atomic)
            DataProtection.applyComplete(to: fileURL)
            StoreSchema.writeMeta(for: fileURL, count: entries.count)
        } catch {
            AppErrorCenter.shared.report("前瞻登记保存失败，刚才的改动可能没存入：请重试，仍失败请先导出备份再联系助手。")
        }
    }
    func add(_ e: ForecastEntry) { entries.insert(e, at: 0); save() }
    func setStatus(_ e: ForecastEntry, _ s: String) {
        if let i = entries.firstIndex(where: { $0.id == e.id }) { entries[i].status = s; save() }
    }
    func remove(_ e: ForecastEntry) { entries.removeAll { $0.id == e.id }; save() }
    func exportData() -> Data {
        (try? JSONEncoder().encode(ForecastExport(schemaVersion: StoreSchema.current, entries: entries))) ?? Data()
    }
    @discardableResult
    func importData(_ data: Data) -> Int {
        let list: [ForecastEntry]?
        if let wrapped = try? JSONDecoder().decode(ForecastExport.self, from: data) { list = wrapped.entries }
        else { list = try? JSONDecoder().decode([ForecastEntry].self, from: data) }
        guard let list = list else { return 0 }
        var n = 0
        for e in list where !entries.contains(where: { $0.id == e.id }) { entries.append(e); n += 1 }
        if n > 0 { save() }
        return n
    }
}

struct ForecastView: View {
    @StateObject private var store = ForecastStore()
    @State private var showingNew = false
    @State private var exportCache: URL?
    // UI 2.1 第6批：删除前瞻登记须确认（冻结断语原文是唯一输入，引擎无法重算用户原话）
    @State private var pendingDeleteEntry: ForecastEntry? = nil
    @State private var showDeleteConfirm = false
    @State private var exportNote = ""
    static func writeExport(_ data: Data, _ name: String) -> URL? {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        guard !data.isEmpty else { return nil }
        do { try data.write(to: url, options: .atomic); return url } catch { return nil }
    }
    var body: some View {
        List {
            if !exportNote.isEmpty {
                Text(exportNote.scriptConverted).font(.caption).foregroundStyle(Ky.cinnabar)
            }
            if store.entries.isEmpty {
                KyEmptyState(icon: "bookmark", title: "还没有登记", message: "规矩：断语写下就冻结，到期只标命中与否、不许改原文——这是咱们断得准不准的账本。")
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: KanyuV6.Metric.spaceS, leading: KanyuV6.Metric.pageInset, bottom: KanyuV6.Metric.spaceS, trailing: KanyuV6.Metric.pageInset))
            }
            if !store.entries.isEmpty {
                AutoModuleAIPanel(title: "前瞻回验", facts: ["待验", "命中", "部分", "未中"].map { status in LocalAIFact(id: status, title: status, value: "\(store.entries.filter { $0.status == status }.count) 条") }, rule: "本地冻结记录状态计数 · 不读取断语原文、不修改登记")
            }
            ForEach(store.entries) { e in
                VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceXS) {
                    HStack(spacing: KanyuV6.Metric.spaceS) {
                        Text(e.personName).font(.subheadline).fontWeight(.semibold).foregroundStyle(Ky.ink)
                        Text("\(String(e.targetYear)) 年").font(.caption).foregroundStyle(Ky.gold)
                        Spacer()
                        Menu {
                            ForEach(["待验", "命中", "部分", "未中"], id: \.self) { s in
                                Button(s.scriptConverted) { store.setStatus(e, s) }
                            }
                        } label: {
                            Text(e.status.scriptConverted).font(KanyuV6.Typography.badge)
                                .padding(.horizontal, KanyuV6.Metric.badgePaddingH).padding(.vertical, KanyuV6.Metric.badgePaddingV)
                                .background(e.status == "命中" ? Ky.jade.opacity(0.18)
                                            : e.status == "未中" ? Ky.cinnabar.opacity(0.14) : Ky.bg)
                                .clipShape(Capsule()).foregroundStyle(Ky.ink)
                        }
                    }
                    Text(e.text).font(.callout).foregroundStyle(Ky.ink)
                }
                // 长按菜单与行内状态钮/滑动删除同集：整行长按即可标状态或删除，删除仍走同一确认框
                .contextMenu {
                    Menu {
                        ForEach(["待验", "命中", "部分", "未中"], id: \.self) { s in
                            Button(s.scriptConverted) { store.setStatus(e, s) }
                        }
                    } label: { Label("标状态".scriptConverted, systemImage: "checkmark.seal") }
                    Button(role: .destructive) {
                        pendingDeleteEntry = e
                        showDeleteConfirm = true
                    } label: { Label("删除".scriptConverted, systemImage: "trash") }
                }
                .swipeActions(edge: .trailing) {
                    Button(role: .destructive) {
                        pendingDeleteEntry = e
                        showDeleteConfirm = true
                    } label: { Label("删除".scriptConverted, systemImage: "trash") }
                    .tint(Ky.cinnabar)
                }
            }
        }
        .confirmationDialog("删除前瞻登记？".scriptConverted, isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("删除".scriptConverted, role: .destructive) {
                KyV6.warning()
                if let e = pendingDeleteEntry { store.remove(e) }
                pendingDeleteEntry = nil
            }
            Button("取消".scriptConverted, role: .cancel) { pendingDeleteEntry = nil }
        } message: {
            if let e = pendingDeleteEntry {
                Text("将删除「\(e.personName)」\(e.targetYear) 年的冻结断语，原文删后无法从引擎重算。".scriptConverted)
            }
        }
        .navigationTitle("前瞻登记".scriptConverted)
        // 登记增删/标状态后旧导出文件作废，分享前须重新生成
        .onChange(of: store.entries.map { "\($0.id.uuidString)|\($0.status)" }) { _, _ in exportCache = nil }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Ky.bg, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .scrollContentBackground(.hidden)
        .listRowSeparatorTint(Ky.line)
        .environment(\.defaultMinListRowHeight, KanyuV6.Metric.listRowMinHeight)
        .background(Ky.bg)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                HStack(spacing: KanyuV6.Metric.spaceM) {
                    if let u = exportCache {
                        ShareLink(item: u) { Image(systemName: "square.and.arrow.up").font(.system(size: KanyuV6.Metric.shareIconSize, weight: .semibold)).foregroundStyle(Ky.qingdai) }.accessibilityLabel("导出前瞻登记".scriptConverted).accessibilityShowsLargeContentViewer()
                    } else {
                        Button { if let u = Self.writeExport(store.exportData(), "forecasts-export.json") { exportCache = u; exportNote = "" } else { exportNote = "导出失败：无法写入临时文件，请重试。"; KyV6.failure(exportNote.scriptConverted) } } label: { Image(systemName: "square.and.arrow.up").font(.system(size: KanyuV6.Metric.shareIconSize, weight: .semibold)).foregroundStyle(Ky.qingdai) }.accessibilityLabel("导出前瞻登记".scriptConverted).accessibilityShowsLargeContentViewer()
                    }
                    Button { showingNew = true } label: { Image(systemName: "plus").font(.system(size: KanyuV6.Metric.shareIconSize, weight: .semibold)).foregroundStyle(Ky.qingdai) }.accessibilityLabel("新增前瞻登记".scriptConverted).accessibilityShowsLargeContentViewer()
                }
            }
        }
        .sheet(isPresented: $showingNew) { ForecastFormView(store: store).presentationDragIndicator(.visible).presentationCornerRadius(KanyuV6.Metric.cardRadius).presentationBackground(Ky.bg) }
    }
}

struct ForecastFormView: View {
    @ObservedObject var store: ForecastStore
    @State private var personName = ""
    @State private var text = ""
    @State private var year = Calendar.current.component(.year, from: Date()) + 1
    private enum Field { case name, text }
    @FocusState private var focusedField: Field?
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            Form {
                TextField("人物（姓名）", text: $personName).submitLabel(.next).autocorrectionDisabled().textContentType(.name)
                    .focused($focusedField, equals: .name)
                    .onSubmit { focusedField = .text }
                Stepper("目标年份：\(year)".scriptConverted, value: $year, in: 2024...2100).tint(Ky.qingdai).accessibilityValue("\(year)年").sensoryFeedback(.selection, trigger: year)
                TextField("断语原文（写下冻结，不可改）".scriptConverted, text: $text, axis: .vertical).lineLimit(3...6).autocorrectionDisabled()
                    .focused($focusedField, equals: .text)
                if personName.trimmingCharacters(in: .whitespaces).isEmpty
                    || text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text("人物与断语原文都必填（只填空格不算），填好后右上角「登记」才可用。".scriptConverted)
                        .font(.caption).foregroundStyle(Ky.cinnabar)
                }
            }
            .navigationTitle("新登记".scriptConverted)
            .listRowSeparatorTint(Ky.line)
            .environment(\.defaultMinListRowHeight, KanyuV6.Metric.listRowMinHeight)
        .scrollDismissesKeyboard(.interactively)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Ky.bg, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .scrollContentBackground(.hidden)
            .background(Ky.bg)
            .toolbar {
                // 断语原文多行框回车是换行，靠键盘上方「完成」收键盘
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("完成".scriptConverted) { focusedField = nil }.foregroundStyle(Ky.qingdai)
                }
                ToolbarItem(placement: .cancellationAction) { Button("取消".scriptConverted) { dismiss() }.foregroundStyle(Ky.qingdai) }
                ToolbarItem(placement: .confirmationAction) {
                    Button("登记".scriptConverted) {
                        store.add(ForecastEntry(personName: personName, text: text, targetYear: year))
                        KyV6.success("前瞻断语已登记".scriptConverted)
                        dismiss()
                    }.foregroundStyle(Ky.qingdai).fontWeight(.semibold).disabled(personName.trimmingCharacters(in: .whitespaces).isEmpty || text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            // 已填姓名或断语原文时禁下滑关闭，防误滑丢稿；取消/登记不受影响
            .interactiveDismissDisabled(!personName.isEmpty || !text.isEmpty)
        }
    }
}
