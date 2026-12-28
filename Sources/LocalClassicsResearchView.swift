import SwiftUI

/// Uses only included lines already stored in ClassicsData. No generated quotations.
@MainActor
struct LocalClassicsResearchView: View {
    @State private var query = ""
    @State private var submitted = ""
    @State private var results: [ClassicEvidenceEntry] = []
    /// 658：截断前全部命中数与本次检索耗时（毫秒），与展示条数分开报。
    @State private var totalCount = 0
    @State private var elapsedMs: Double?
    /// 658 来源筛选（nil=全部书目）与最近搜索（只存检索词，封顶 8）。
    @State private var bookFilter: String?
    @AppStorage("kanyu.classics.recentSearches") private var recentRaw = ""
    /// 659 收藏条目 id（只存 id，封顶 50）与只看收藏开关。
    @AppStorage("kanyu.classics.favorites") private var favoritesRaw = ""
    @State private var favoritesOnly = false
    /// 660 阅读历史条目 id（只存 id，封顶 20）。
    @AppStorage("kanyu.classics.readingHistory") private var readingRaw = ""
    private var readingIDs: [String] {
        readingRaw.split(separator: "\n").map(String.init).filter { !$0.isEmpty }
    }
    private var favoriteIDs: [String] {
        favoritesRaw.split(separator: "\n").map(String.init).filter { !$0.isEmpty }
    }
    private var recentSearches: [String] {
        recentRaw.split(separator: "\n").map(String.init).filter { !$0.isEmpty }
    }
    private var visibleResults: [ClassicEvidenceEntry] {
        var rows = results
        if let bookFilter { rows = rows.filter { $0.book == bookFilter } }
        if favoritesOnly { rows = rows.filter { favoriteIDs.contains($0.id) } }
        return rows
    }
    private func markRead(_ entry: ClassicEvidenceEntry) {
        readingRaw = ClassicRetrievalIndex
            .updatedReadingHistory(readingIDs, adding: entry.id).joined(separator: "\n")
    }
    private func toggleFavorite(_ entry: ClassicEvidenceEntry) {
        favoritesRaw = ClassicRetrievalIndex
            .toggledFavorites(favoriteIDs, id: entry.id).joined(separator: "\n")
    }

    /// 658 语料缓存：`static let` 只在首次访问时构建一次，之后全程复用，
    /// 不随视图重绘或每次检索重建（计划中「每次 filter/flatMap 重建」与现码不符，
    /// 本批只加此注释锁定语义，不改构建逻辑）。
    static let corpus: [ClassicEvidenceEntry] = ClassicsData.books.flatMap { book in
        book.chapters.filter { $0.status == "included" }.flatMap { chapter in
            chapter.lines.filter { !$0.orig.isEmpty }.map { line in
                ClassicEvidenceEntry(id: [book.id, "/", chapter.id, "/", line.id].joined(),
                    book: book.title, chapter: chapter.no + " " + chapter.title,
                    source: chapter.source, lineNumber: line.n, original: line.orig,
                    paraphrase: line.baihua, note: line.note, sourceURL: book.sourceURL)
            }
        }
    }

    private var report: String {
        var lines: [String] = [
            "离线古籍检索报告",
            "本地库版本：" + ClassicsData.version,
            "检索词：" + submitted,
            "命中：共 \(totalCount) 条，展示 \(results.count) 条（语料 \(Self.corpus.count) 条）",
            ClassicRetrievalIndex.querySemantics,
            ClassicRetrievalIndex.weightNote,
            "原文、既有白话疏解与校勘分开列示；文本相关性不代表规则适用或预测有效性。"
        ]
        for entry in results {
            let heading = "\(entry.book) · \(entry.chapter) · 第\(entry.lineNumber)句"
            let note = entry.note.isEmpty ? "本库未记录异文" : entry.note
            lines.append("")
            lines.append(heading)
            lines.append("出处：" + entry.source)
            lines.append("原文：" + entry.original)
            lines.append("既有白话：" + entry.paraphrase)
            lines.append("校勘：" + note)
            lines.append("来源链接：" + entry.sourceURL)
        }
        return lines.joined(separator: "\n")
    }

    private func search() {
        submitted = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let clock = ContinuousClock()
        let start = clock.now
        let outcome = KyPerf.measure(.classicsSearch, count: { $0.totalCount }) {
            ClassicRetrievalIndex.searchDetailed(submitted, entries: Self.corpus)
        }
        let duration = clock.now - start
        elapsedMs = Double(duration.components.seconds) * 1000
            + Double(duration.components.attoseconds) / 1e15
        results = outcome.entries
        totalCount = outcome.totalCount
        bookFilter = nil
        if !submitted.isEmpty {
            recentRaw = ClassicRetrievalIndex
                .updatedRecentSearches(recentSearches, adding: submitted)
                .joined(separator: "\n")
        }
    }

    /// 658 原文高亮：命中词（原词＋扩展词）朱砂加粗，其余原样；
    /// 分段拼接恒等于原文，VoiceOver 仍读整句原文。
    private func highlightedOriginal(_ entry: ClassicEvidenceEntry) -> Text {
        ClassicRetrievalIndex.highlightSegments(entry.original, query: submitted)
            .reduce(Text("")) { acc, segment in
                acc + (segment.highlighted
                    ? Text(segment.text).foregroundStyle(Ky.cinnabar).bold()
                    : Text(segment.text))
            }
    }

    private var suggestions: [String] { ClassicRetrievalIndex.suggestions(for: submitted) }

    private var elapsedText: String {
        guard let elapsedMs else { return "" }
        return " · 耗时 ".scriptConverted + String(format: "%.1f", elapsedMs) + " ms"
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: KanyuV6.Metric.spaceM) {
                Text("离线古籍智库".scriptConverted).font(KanyuV6.Typography.pageTitle).accessibilityAddTraits(.isHeader)
                Text("现有本地库 \(ClassicsData.version) · \(Self.corpus.count) 条已收录原文。检索优先匹配原文，随后考虑篇名、白话和校勘；只查已收录篇目。".scriptConverted)
                    .font(.footnote).foregroundStyle(Ky.sub)
                Text((ClassicRetrievalIndex.querySemantics + ClassicRetrievalIndex.weightNote).scriptConverted)
                    .font(.caption).foregroundStyle(Ky.sub)
                VStack(alignment: .leading, spacing: 10) {
                    TextField("例如：月令 用神".scriptConverted, text: $query)
                        .textFieldStyle(.roundedBorder).submitLabel(.search).autocorrectionDisabled().textInputAutocapitalization(.never)
                        .onSubmit { search() }
                        .accessibilityLabel("古籍检索词".scriptConverted).accessibilityHint("只查本机已收录原文".scriptConverted)
                        .accessibilityIdentifier("classics.query")
                    Button("本机检索".scriptConverted) { search() }.buttonStyle(KyPrimaryButton()).accessibilityIdentifier("classics.search")
                    if !recentSearches.isEmpty {
                        HStack {
                            Text("最近".scriptConverted).font(.caption).foregroundStyle(Ky.sub)
                            ForEach(recentSearches.prefix(4), id: \.self) { keyword in
                                Button(keyword) { query = keyword; search() }
                                    .buttonStyle(.bordered)
                                    .accessibilityLabel("最近搜索：".scriptConverted + keyword)
                            }
                            Button("清除".scriptConverted) { recentRaw = "" }
                                .buttonStyle(.borderless).font(.caption)
                                .accessibilityLabel("清除最近搜索".scriptConverted)
                        }
                    }
                    HStack {
                        ForEach(["月令", "格局", "用神", "调候"], id: \.self) { keyword in
                            Button(keyword) { query = keyword; search() }.buttonStyle(.bordered).accessibilityLabel("快捷检索：".scriptConverted + keyword)
                        }
                    }
                }.kyCard()
                if !favoriteIDs.isEmpty || !readingIDs.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        if !favoriteIDs.isEmpty {
                            ShareLink(item: ClassicRetrievalIndex.favoritesExportText(
                                favoriteIDs: favoriteIDs, entries: Self.corpus)) {
                                Label("导出收藏 \(favoriteIDs.count) 条".scriptConverted,
                                      systemImage: "star.square.on.square")
                                    .font(.caption).frame(minHeight: KanyuV6.Metric.minimumHitTarget)
                            }.accessibilityIdentifier("classics.exportFavorites")
                        }
                        if !favoriteIDs.isEmpty {
                            Text("未读收藏 \(ClassicRetrievalIndex.unreadFavoriteIDs(favoriteIDs: favoriteIDs, readingIDs: readingIDs).count) 条".scriptConverted)
                                .font(.caption).foregroundStyle(Ky.sub)
                                .accessibilityIdentifier("classics.unreadFavorites")
                        }
                        if !readingIDs.isEmpty {
                            ShareLink(item: ClassicRetrievalIndex.readingExportText(
                                readingIDs: readingIDs, entries: Self.corpus)) {
                                Label("导出阅读记录".scriptConverted, systemImage: "book.pages")
                                    .font(.caption).frame(minHeight: KanyuV6.Metric.minimumHitTarget)
                            }.accessibilityIdentifier("classics.exportReading")
                            Text("最近阅读 \(readingIDs.count) 条".scriptConverted)
                                .font(.caption).foregroundStyle(Ky.sub)
                                .accessibilityIdentifier("classics.readHistory")
                            Button("清除阅读记录".scriptConverted) { readingRaw = "" }
                                .buttonStyle(.borderless).font(.caption).frame(minHeight: KanyuV6.Metric.minimumHitTarget)
                                .accessibilityLabel("清除阅读记录".scriptConverted)
                        }
                    }
                    }
                }
                if !submitted.isEmpty {
                    Text("检索词：".scriptConverted + submitted + " · 共 \(totalCount) 条命中，展示 \(results.count) 条 · 语料 \(Self.corpus.count) 条".scriptConverted + elapsedText)
                        .font(.subheadline.weight(.semibold)).accessibilityAddTraits(.isHeader)
                    if !results.isEmpty {
                        Text("按书目（展示条目）：".scriptConverted + ClassicRetrievalIndex.bookCounts(in: results)
                            .map { "\($0.0) \($0.1) 条" }.joined(separator: " · "))
                            .font(.caption).foregroundStyle(Ky.sub)
                            .accessibilityIdentifier("classics.bookCounts")
                    }
                    if results.isEmpty {
                        VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceS) {
                            KanyuV6EmptyState(
                                symbol: "books.vertical",
                                title: "本地库没有命中",
                                message: "多词检索是 AND：任一词未命中就没有结果。可以试试下面的改词建议；不会让 AI 补造缺失古籍。")
                            if !suggestions.isEmpty {
                                HStack {
                                    ForEach(suggestions, id: \.self) { suggestion in
                                        Button(suggestion) { query = suggestion; search() }
                                            .buttonStyle(.bordered)
                                            .accessibilityLabel("快捷检索：".scriptConverted + suggestion)
                                    }
                                }
                            }
                        }.kyCard()
                    } else {
                        AutoModuleAIPanel(title: "古籍检索 · " + submitted,
                            facts: results.map { entry in
                                LocalAIFact(id: entry.id, title: entry.source + " 第\(entry.lineNumber)句", value: entry.original)
                            },
                            rule: "仅原文检索结果 · 既有白话与校勘见下方",
                            reportEvidence: report)
                        HStack(spacing: 12) {
                            Toggle("只看收藏".scriptConverted, isOn: $favoritesOnly)
                                .font(.caption).fixedSize().tint(Ky.qingdai)
                                .sensoryFeedback(.selection, trigger: favoritesOnly)
                                .accessibilityIdentifier("classics.favoritesOnly")
                            ShareLink(item: ClassicRetrievalIndex.exportText(
                                query: submitted, entries: visibleResults,
                                totalCount: totalCount)) {
                                Label("导出检索结果文本".scriptConverted, systemImage: "square.and.arrow.up")
                                    .font(.caption).frame(minHeight: KanyuV6.Metric.minimumHitTarget)
                            }.accessibilityIdentifier("classics.exportText")
                        }
                        if ClassicRetrievalIndex.books(in: results).count > 1 {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach([nil] + ClassicRetrievalIndex.books(in: results).map { Optional($0) },
                                            id: \.self) { book in
                                        let active = bookFilter == book
                                        Button { bookFilter = book } label: {
                                            Text(book ?? "全部书目".scriptConverted)
                                                .font(.caption)
                                                .fontWeight(active ? .bold : .medium)
                                                .padding(.horizontal, 10).padding(.vertical, 6)
                                                .background(active ? Ky.qingdai : Ky.elevated)
                                                .foregroundStyle(active ? Color.white : Ky.ink)
                                                .clipShape(Capsule())
                                        }.buttonStyle(.plain)
                                            .accessibilityLabel("来源筛选：".scriptConverted + (book ?? "全部书目".scriptConverted))
                                            .accessibilityAddTraits(active ? [.isSelected] : [])
                                    }
                                }
                            }
                            if bookFilter != nil {
                                Text("来源筛选后展示 \(visibleResults.count) / \(results.count) 条（命中总数不变）".scriptConverted)
                                    .font(.caption).foregroundStyle(Ky.sub)
                            }
                        }
                        ForEach(visibleResults) { entry in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(entry.book + " · " + entry.chapter).font(.headline)
                                    Spacer()
                                    Button { toggleFavorite(entry) } label: {
                                        Image(systemName: favoriteIDs.contains(entry.id)
                                              ? "star.fill" : "star")
                                            .foregroundStyle(favoriteIDs.contains(entry.id)
                                                             ? Ky.cinnabar : Ky.sub)
                                    }.buttonStyle(.plain)
                                        .frame(minWidth: 44, minHeight: 44)
                                        .contentShape(Rectangle())
                                        .accessibilityLabel(favoriteIDs.contains(entry.id)
                                            ? "取消收藏此条".scriptConverted : "收藏此条".scriptConverted)
                                        .accessibilityIdentifier("classics.favorite")
                                    Button(readingIDs.first == entry.id ? "已读".scriptConverted : "记为已读".scriptConverted) {
                                        markRead(entry)
                                    }.buttonStyle(.borderless).font(.caption)
                                        .accessibilityLabel("记为已读：".scriptConverted + entry.book + " " + entry.chapter)
                                        .accessibilityIdentifier("classics.markRead")
                                }
                                Text(entry.source + " · 第\(entry.lineNumber)句".scriptConverted).font(.caption).foregroundStyle(Ky.sub)
                                highlightedOriginal(entry).font(.body).textSelection(.enabled)
                                .accessibilityLabel(entry.original)
                                Text("命中：".scriptConverted + ClassicRetrievalIndex.hitExplanation(submitted, entry: entry)
                                    + "（只查库内原文，未收录不补造）".scriptConverted)
                                    .font(.caption).foregroundStyle(Ky.sub)
                                DisclosureGroup("既有白话与校勘".scriptConverted) {
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text(entry.paraphrase).font(.footnote)
                                        if !entry.note.isEmpty { Text("校勘：".scriptConverted + entry.note).font(.caption) }
                                        Text(entry.sourceURL).font(.caption2).textSelection(.enabled)
                                    }.foregroundStyle(Ky.sub)
                                }
                            }.kyCard()
                            .accessibilityAction(named: favoriteIDs.contains(entry.id)
                                                 ? "取消收藏".scriptConverted : "收藏".scriptConverted) {
                                toggleFavorite(entry)
                            }
                        }
                        NavigationLink {
                            LocalEvidenceReportView(title: "古籍检索报告", report: report)
                        } label: { Label("导出本次完整检索依据".scriptConverted, systemImage: "doc.text") }
                            .buttonStyle(KyPrimaryButton())
                    }
                }
                NavigationLink("浏览原古籍目录".scriptConverted) { ClassicsView() }.buttonStyle(KanyuV6SecondaryButton()).accessibilityHint("打开原古籍目录浏览".scriptConverted)
            }.padding(KanyuV6.Metric.pageInset).padding(.bottom, 60)
        }
        .background(Ky.bg).scrollDismissesKeyboard(.interactively)
        .navigationTitle("古籍智库".scriptConverted).navigationBarTitleDisplayMode(.inline)
        .onChange(of: query) { _, newValue in
            if newValue.trimmingCharacters(in: .whitespacesAndNewlines) != submitted {
                results = []; submitted = ""; totalCount = 0; elapsedMs = nil
            }
        }
    }
}
