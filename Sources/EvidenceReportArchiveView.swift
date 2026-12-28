import SwiftUI

@MainActor
struct EvidenceReportArchiveView: View {
    /// 非 nil 时锁定该命主（调用方传入）：只扫该 UUID，不出现人物筛选，隔离不放宽。
    var ownerID: UUID? = nil
    @ObservedObject private var peopleStore = PeopleStore.shared
    @State private var items: [EvidenceReportArchive.Item] = []
    @State private var error = ""
    @State private var query = ""
    @State private var filter: OwnerFilter = .all
    /// 660 批量删除确认（只删当前筛选可见项，删前二次确认）。
    @State private var confirmBatchDelete = false
    @State private var deleteNotice = ""
    /// 661 归档排序（只影响展示顺序，不改存储）。
    @State private var sortMode: SortMode = .newest
    enum SortMode: String, CaseIterable {
        case newest = "最新在前"
        case oldest = "最早在前"
        case title = "标题"
    }
    /// 排序比较（纯函数）：同刻/同名时以标题/时刻兜底保稳定序。
    nonisolated static func isOrderedBefore(
        _ a: (title: String, date: Date), _ b: (title: String, date: Date),
        mode: SortMode) -> Bool {
        switch mode {
        case .newest:
            return a.date != b.date ? a.date > b.date : a.title < b.title
        case .oldest:
            return a.date != b.date ? a.date < b.date : a.title < b.title
        case .title:
            return a.title != b.title ? a.title < b.title : a.date > b.date
        }
    }

    enum OwnerFilter: Equatable {
        case all
        case publicOnly
        case owner(UUID)
    }

    static func store() throws -> EvidenceReportArchive {
        let root = try FileManager.default.url(for: .documentDirectory, in: .userDomainMask,
                                               appropriateFor: nil, create: true)
        return EvidenceReportArchive(root: root.appendingPathComponent("KanyuEvidenceReports", isDirectory: true))
    }

    /// 搜索匹配（纯函数可测）：标题或命主姓名命中即显示；空查询全显示。
    nonisolated static func matches(title: String, ownerName: String, query: String) -> Bool {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return true }
        return title.localizedCaseInsensitiveContains(q)
            || ownerName.localizedCaseInsensitiveContains(q)
    }

    /// 659 按类型统计（纯函数）：按标题关键词粗分，只作归档浏览计数，
    /// 不改报告内容与归类存储；未命中关键词计「其他」。
    nonisolated static func categoryCounts(titles: [String]) -> [(String, Int)] {
        let rules: [(String, [String])] = [
            ("八字", ["八字"]), ("紫微", ["紫微"]), ("奇门", ["奇门"]),
            ("堪舆/择吉", ["堪舆", "择吉", "罗盘", "户型"]),
            ("古籍", ["古籍"]), ("三术合参", ["三术", "合参"]),
        ]
        var counts: [String: Int] = [:]
        for title in titles {
            let hit = rules.first { rule in rule.1.contains { title.contains($0) } }?.0 ?? "其他"
            counts[hit, default: 0] += 1
        }
        return (rules.map(\.0) + ["其他"]).compactMap { name in
            counts[name].map { (name, $0) }
        }
    }

    /// 662 归档时间跨度（纯函数）：最早与最新相差整天数；
    /// 无日期返回 nil，单份为 0。不改报告内容。
    nonisolated static func dateSpanDays(dates: [Date]) -> Int? {
        guard let first = dates.min(), let last = dates.max() else { return nil }
        return max(0, Calendar.current.dateComponents(
            [.day], from: first, to: last).day ?? 0)
    }

    /// 660 批量删除安全判定（纯函数）：只许删归档根目录下以记录 UUID
    /// 命名的文件夹，路径或命名对不上的一律跳过不删。
    nonisolated static func isSafeArchiveFolder(folderName: String,
                                                recordID: UUID) -> Bool {
        folderName == recordID.uuidString
    }

    /// 660 搜索高亮分段（复用古籍高亮纯函数）：拼接恒等于原文。
    nonisolated static func highlightSegments(
        _ text: String, query: String) -> [ClassicRetrievalIndex.HighlightSegment] {
        ClassicRetrievalIndex.highlightSegments(text, query: query)
    }

    private func highlighted(_ text: String) -> Text {
        Self.highlightSegments(text, query: query)
            .reduce(Text("")) { acc, segment in
                acc + (segment.highlighted
                    ? Text(segment.text).foregroundStyle(Ky.cinnabar).bold()
                    : Text(segment.text))
            }
    }

    /// 660 批量删除当前筛选可见报告：逐项核文件夹命名与父目录，
    /// 对不上跳过；删后刷新并明示成功/跳过数。不碰筛选外报告。
    private func deleteVisible() {
        var deleted = 0, skipped = 0
        let rootPath = (try? Self.store().root.path) ?? ""
        for item in visibleItems {
            let folder = item.pdfURL.deletingLastPathComponent()
            guard Self.isSafeArchiveFolder(folderName: folder.lastPathComponent,
                                          recordID: item.record.id),
                  folder.deletingLastPathComponent().path == rootPath
            else { skipped += 1; continue }
            do {
                try FileManager.default.removeItem(at: folder)
                deleted += 1
            } catch { skipped += 1 }
        }
        deleteNotice = "已删除 \(deleted) 份"
            + (skipped > 0 ? "，跳过 \(skipped) 份（路径核对未通过或删除失败）" : "")
            + "。只删当前筛选可见项。"
        refresh()
    }

    private func ownerName(for id: UUID?) -> String {
        guard let id else { return "公共资料" }
        if let person = peopleStore.people.first(where: { $0.id == id }) {
            return person.name.isEmpty ? "未命名命主" : person.name
        }
        // 人物档案已删但报告还在：不隐藏、不冒充他人，短 UUID 仅作区分。
        return "已删除人物 · \(id.uuidString.prefix(8))"
    }

    private var visibleItems: [EvidenceReportArchive.Item] {
        items.filter { item in
            let inScope: Bool
            switch filter {
            case .all: inScope = true
            case .publicOnly: inScope = item.record.ownerID == nil
            case .owner(let id): inScope = item.record.ownerID == id
            }
            return inScope && Self.matches(title: item.record.title,
                                           ownerName: ownerName(for: item.record.ownerID),
                                           query: query)
        }
        .sorted { lhs, rhs in
            Self.isOrderedBefore(
                (lhs.record.title, lhs.record.createdAt),
                (rhs.record.title, rhs.record.createdAt), mode: sortMode)
        }
    }

    private struct Chip: Identifiable {
        let filter: OwnerFilter
        let title: String
        let count: Int
        var id: String {
            switch filter {
            case .all: return "all"
            case .publicOnly: return "public"
            case .owner(let id): return id.uuidString
            }
        }
    }

    /// 筛选胶囊：全部 / 公共 / 各命主（按 UUID 精确匹配）/ 已删除人物孤儿归档。
    private var chips: [Chip] {
        var result = [
            Chip(filter: .all, title: "全部", count: items.count),
            Chip(filter: .publicOnly, title: "公共资料",
                 count: items.filter { $0.record.ownerID == nil }.count),
        ]
        for person in peopleStore.people {
            result.append(Chip(filter: .owner(person.id),
                               title: person.name.isEmpty ? "未命名命主" : person.name,
                               count: items.filter { $0.record.ownerID == person.id }.count))
        }
        let known = Set(peopleStore.people.map(\.id))
        let orphans = Set(items.compactMap(\.record.ownerID)).subtracting(known)
            .sorted { $0.uuidString < $1.uuidString }
        for id in orphans {
            result.append(Chip(filter: .owner(id), title: ownerName(for: id),
                               count: items.filter { $0.record.ownerID == id }.count))
        }
        return result
    }

    private func refresh() {
        do {
            // 锁定命主时仍按 UUID 扫；未锁定时扫全部后在内存按 UUID 筛，计数与筛选同源。
            let scope: EvidenceReportArchive.Scope = ownerID.map { .owner($0) } ?? .all
            items = try Self.store().scan(scope: scope)
            error = ""
        } catch {
            items = []
            self.error = "无法读取资料报告归档。"
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: KanyuV6.Metric.spaceM) {
                Text("资料报告归档".scriptConverted).font(KanyuV6.Typography.pageTitle).accessibilityAddTraits(.isHeader)
                Text("仅列出主动保存的资料 PDF；按命主 UUID 隔离，不并入旧版姓名归档。".scriptConverted)
                    .font(.footnote).foregroundStyle(Ky.sub)
                HStack(spacing: KanyuV6.Metric.spaceS) {
                    Image(systemName: "magnifyingglass").foregroundStyle(Ky.sub).accessibilityHidden(true)
                    TextField("搜索标题或命主姓名".scriptConverted, text: $query)
                        .textFieldStyle(.plain)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .submitLabel(.search)
                        .accessibilityLabel("搜索归档报告".scriptConverted)
                        .accessibilityIdentifier("archive.search")
                    if !query.isEmpty {
                        Button { query = "" } label: { Image(systemName: "xmark.circle.fill").frame(width: KanyuV6.Metric.minimumHitTarget, height: KanyuV6.Metric.minimumHitTarget).contentShape(Rectangle()) }
                            .buttonStyle(.plain).foregroundStyle(Ky.sub)
                            .accessibilityLabel("清除搜索".scriptConverted)
                    }
                }
                .padding(.horizontal, KanyuV6.Metric.rowGap).padding(.vertical, KanyuV6.Metric.spaceS)
                .background(Ky.card)
                .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous)
                    .strokeBorder(Ky.line, lineWidth: KanyuV6.Metric.hairline)
                    .allowsHitTesting(false))
                if ownerID == nil {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: KanyuV6.Metric.spaceS) {
                            ForEach(chips) { chip in
                                let active = filter == chip.filter
                                Button { filter = chip.filter } label: {
                                    Text("\(chip.title) \(chip.count)")
                                        .font(.caption)
                                        .fontWeight(active ? .bold : .medium)
                                        .padding(.horizontal, KanyuV6.Metric.badgePaddingH).padding(.vertical, KanyuV6.Metric.badgePaddingV)
                                        .background(active ? Ky.qingdai : Ky.elevated)
                                        .foregroundStyle(active ? Color.white : Ky.ink)
                                        .clipShape(Capsule())
                                        .overlay(Capsule().strokeBorder(active ? Ky.qingdai : Ky.line, lineWidth: KanyuV6.Metric.hairline))
                                }.buttonStyle(.plain)
                                    .accessibilityLabel("筛选 ".scriptConverted + chip.title + "，\(chip.count) 份".scriptConverted)
                                    .accessibilityAddTraits(active ? [.isSelected] : [])
                            }
                        }
                    }
                }
                if !error.isEmpty { Text(error.scriptConverted).foregroundStyle(Ky.cinnabar) }
                if error.isEmpty {
                    Text("显示 \(visibleItems.count) / 共 \(items.count) 份".scriptConverted)
                        .font(.caption).foregroundStyle(Ky.sub)
                    if !items.isEmpty {
                        Text("按类型：".scriptConverted + Self.categoryCounts(titles: items.map(\.record.title))
                            .map { "\($0.0.scriptConverted) \($0.1) 份" }.joined(separator: " · "))
                            .font(.caption).foregroundStyle(Ky.sub)
                            .accessibilityLabel("归档按类型统计".scriptConverted)
                        if let span = Self.dateSpanDays(
                            dates: items.map(\.record.createdAt)) {
                            Text(span == 0
                                 ? "归档时间跨度：同一天内".scriptConverted
                                 : "归档时间跨度：\(span) 天（最早到最新）".scriptConverted)
                                .font(.caption).foregroundStyle(Ky.sub)
                                .accessibilityIdentifier("archive.dateSpan")
                        }
                    }
                }
                if items.count > 1 {
                    Picker("排序".scriptConverted, selection: $sortMode) {
                        ForEach(SortMode.allCases, id: \.self) { mode in
                            Text(mode.rawValue.scriptConverted).tag(mode)
                        }
                    }.pickerStyle(.segmented).tint(Ky.qingdai).sensoryFeedback(.selection, trigger: sortMode)
                        .accessibilityIdentifier("archive.sort")
                        .accessibilityHint("只改变列表展示顺序，不改报告文件".scriptConverted)
                }
                if visibleItems.count > 1 {
                    ShareLink(items: visibleItems.map(\.pdfURL)) {
                        Label("批量分享当前筛选的 \(visibleItems.count) 份 PDF".scriptConverted,
                              systemImage: "square.and.arrow.up.on.square").frame(minHeight: KanyuV6.Metric.minimumHitTarget)
                    }.buttonStyle(.bordered)
                        .accessibilityLabel("批量分享当前筛选的 \(visibleItems.count) 份 PDF".scriptConverted)
                        .accessibilityHint("只分享当前搜索与筛选下显示的报告".scriptConverted)
                }
                if !visibleItems.isEmpty {
                    Button(role: .destructive) {
                        confirmBatchDelete = true
                    } label: {
                        Label("批量删除当前筛选的 \(visibleItems.count) 份 PDF".scriptConverted,
                              systemImage: "trash")
                    }.buttonStyle(.bordered)
                        .accessibilityIdentifier("archive.batchDelete")
                        .accessibilityHint("删除前会再次确认，只删当前搜索与筛选下显示的报告".scriptConverted)
                }
                if !deleteNotice.isEmpty {
                    Text(deleteNotice.scriptConverted).font(.caption).foregroundStyle(Ky.sub)
                }
                if visibleItems.isEmpty && error.isEmpty {
                    VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceS) {
                        KanyuV6EmptyState(
                            symbol: "doc.text.magnifyingglass",
                            title: items.isEmpty ? "暂无资料报告"
                                                 : "没有符合条件的报告",
                            message: items.isEmpty
                                ? "在各模块主动保存的资料 PDF 会出现在这里，按命主分开存放。"
                                : "换个搜索词，或清除搜索与筛选查看全部报告。")
                        if !items.isEmpty {
                            Button("清除搜索与筛选".scriptConverted) { query = ""; filter = .all }
                                .buttonStyle(KanyuV6SecondaryButton())
                        }
                    }.kyCard()
                }
                ForEach(visibleItems) { item in
                    VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceS) {
                        highlighted(item.record.title).font(.headline)
                            .accessibilityAddTraits(.isHeader)
                            .accessibilityLabel(item.record.title)
                        Text(item.record.createdAt.formatted(date: .abbreviated, time: .shortened))
                            .font(.caption).foregroundStyle(Ky.sub)
                        Text(ownerName(for: item.record.ownerID))
                            .font(.caption2).foregroundStyle(Ky.sub)
                        ShareLink(item: item.pdfURL) { Label("分享 PDF".scriptConverted, systemImage: "square.and.arrow.up").frame(minHeight: KanyuV6.Metric.minimumHitTarget) }
                            .buttonStyle(.bordered).accessibilityLabel("分享 PDF：".scriptConverted + item.record.title)
                    }.kyCard()
                }
            }.padding(KanyuV6.Metric.pageInset).padding(.bottom, 60)
        }
        .background(Ky.bg).scrollDismissesKeyboard(.interactively)
        .navigationTitle("资料报告归档".scriptConverted).navigationBarTitleDisplayMode(.inline)
        .confirmationDialog(
            "删除当前筛选的 \(visibleItems.count) 份报告 PDF？".scriptConverted,
            isPresented: $confirmBatchDelete, titleVisibility: .visible) {
            Button("删除这 \(visibleItems.count) 份".scriptConverted, role: .destructive) {
                deleteVisible()
            }
            Button("取消".scriptConverted, role: .cancel) {}
        } message: {
            Text("只删除当前搜索与筛选下显示的报告，筛选外的不受影响。删除后不可恢复；命主档案与原始排盘不动。".scriptConverted)
        }
        .onAppear { refresh() }
        .refreshable { refresh() }
    }
}
