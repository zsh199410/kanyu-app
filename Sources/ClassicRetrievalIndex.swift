import Foundation

/// Immutable local records. Retrieval scores rank textual relevance, not predictive accuracy.
struct ClassicEvidenceEntry: Equatable, Identifiable, Sendable {
    let id: String
    let book: String
    let chapter: String
    let source: String
    let lineNumber: Int
    let original: String
    let paraphrase: String
    let note: String
    let sourceURL: String
}

/// 658：一次检索的完整结果。`totalCount` 是截断前的全部命中数，
/// `entries` 是按 `limit` 截断后实际展示的条目，两者不可混报。
struct ClassicSearchOutcome: Equatable, Sendable {
    let entries: [ClassicEvidenceEntry]
    let totalCount: Int
}

enum ClassicRetrievalIndex {
    private static let cacheLock = NSLock()
    private static var fieldCache: [String: [String]] = [:]
    private static func normalizedFields(_ entry: ClassicEvidenceEntry) -> [String] {
        cacheLock.lock(); defer { cacheLock.unlock() }
        if let hit = fieldCache[entry.id] { return hit }
        let fields = [entry.original, entry.chapter, entry.book, entry.paraphrase, entry.note].map(normalized)
        if fieldCache.count >= 512 { fieldCache.removeAll() }
        fieldCache[entry.id] = fields
        return fields
    }

    /// 658 AND/OR 语义明示（与 `searchDetailed` 实现逐项对应，改实现须同步改此文案）：
    /// 多个检索词之间是 AND；单个词与其扩展词之间是 OR。
    static let querySemantics = "多词为 AND：每个词都须命中；每词的同义/关联扩展为 OR：原词或任一扩展词命中即可。"

    /// 658 字段权重（排序分，非相关性百分比，更非预测有效性）。
    /// 顺序与 `normalizedFields` 的字段顺序一致：原文、篇名、书名、白话、校勘。
    static let fieldWeights: [(name: String, points: Int)] = [
        ("原文", 16), ("篇名", 8), ("书名", 4), ("白话", 3), ("校勘", 1),
    ]
    /// 整串检索词在原文中完整出现时的额外加分。
    static let phraseBonus = 30
    /// 仅靠扩展词（非原词）命中时，该词得分折半（向下取整、最低 1 分），
    /// 使原词命中恒排在同等字段的扩展词命中之前。
    static let weightNote = "排序权重：原文16、篇名8、书名4、白话3、校勘1；整串原文命中+30；仅扩展词命中折半。"

    /// 同义/关联扩展表。658 纪律：每条须能在当前本地库底本
    /// （《滴天髓》《子平真诠》，见 ClassicsData）原文或篇名中找到依据，
    /// 无依据不加；扩展词是检索关联词，不宣称与原词严格同义。
    /// 旧表「四化/飞星/坐向/择吉」四组及「冬夏」在当前库原文中零命中
    /// （相应底本未收录），本批删除，待底本收录后再按出处补回；
    /// 「格局→月令」非同义亦非篇名关联，一并删除（月令另有「提纲」一条）。
    static let synonyms: [String: [String]] = [
        // 《滴天髓》通神论二十九《寒暖》、三十《燥湿》；「调候」本身原文未见，仅作入口词。
        "调候": ["寒暖", "燥湿"],
        // 《子平真诠》論四吉神能破格、論四凶神能成格。
        "格局": ["成格", "破格"],
        // 《子平真诠》論用神、論喜忌干支有別；喜神/忌神为关联词，非用神同义词。
        "用神": ["喜神", "忌神"],
        "喜忌": ["喜神", "忌神"],
        // 《滴天髓》通神论十五《月令》：「月令乃提纲之府」。
        "月令": ["提纲"],
        "提纲": ["月令"],
        // 《滴天髓》通神论十七《衰旺》篇名，句中作「旺衰之真机」，两式互通。
        "衰旺": ["旺衰"],
        "旺衰": ["衰旺"],
        // 《子平真诠》論用神配氣候得失；寒暖/燥湿为《滴天髓》对应篇名，属关联扩展。
        "气候": ["氣候", "寒暖", "燥湿"],
        "氣候": ["气候", "寒暖", "燥湿"],
        // 以下为简繁对应：简体见《滴天髓》篇名/原文，繁体见《子平真诠》篇名/原文。
        "伤官": ["傷官"],
        "傷官": ["伤官"],
        "印绶": ["印綬"],
        "印綬": ["印绶"],
        "阳刃": ["陽刃"],
        "陽刃": ["阳刃"],
        "建禄": ["建祿"],
        "建祿": ["建禄"],
        "杂格": ["雜格"],
        "雜格": ["杂格"],
        "行运": ["行運"],
        "行運": ["行运"],
        // 659 简繁对应补：繁体见《子平真诠》篇名/原文用字（論七殺、論正財等）。
        "七杀": ["七殺"],
        "七殺": ["七杀"],
        "官杀": ["官殺"],
        "官殺": ["官杀"],
        "正财": ["正財"],
        "正財": ["正财"],
        "偏财": ["偏財"],
        "偏財": ["偏财"],
        "财星": ["財星"],
        "財星": ["财星"],
    ]
    static func expandedTerms(_ terms: [String]) -> [String] {
        var all = terms
        for term in terms { all += synonyms[term] ?? [] }
        return Array(Set(all)).sorted()
    }

    /// 统一分词：空白与标点/符号为分隔符，去重后排序（与旧 `search` 行为一致）。
    static func terms(in query: String) -> [String] {
        let separators = CharacterSet.whitespacesAndNewlines.union(.punctuationCharacters).union(.symbols)
        return Array(Set(normalized(query).components(separatedBy: separators).filter { !$0.isEmpty })).sorted()
    }

    static func hitFields(_ query: String, entry: ClassicEvidenceEntry) -> [String] {
        let expanded = expandedTerms(terms(in: query))
        return zip(fieldWeights.map { $0.name }, normalizedFields(entry)).compactMap { name, value in
            expanded.contains { value.contains($0) } ? name : nil
        }
    }

    /// 658 命中解释：逐字段说明是原词命中还是扩展词命中（扩展词标注来源词），
    /// 例：「原文（原词：月令）；白话（扩展词：提纲←月令）」。无命中返回空串。
    static func hitExplanation(_ query: String, entry: ClassicEvidenceEntry) -> String {
        let queryTerms = terms(in: query)
        let fields = normalizedFields(entry)
        var parts: [String] = []
        for (index, weight) in fieldWeights.enumerated() {
            let value = fields[index]
            if let exact = queryTerms.first(where: { value.contains($0) }) {
                parts.append("\(weight.name)（原词：\(exact)）")
            } else {
                for term in queryTerms {
                    if let variant = (synonyms[term] ?? []).first(where: { value.contains($0) }) {
                        parts.append("\(weight.name)（扩展词：\(variant)←\(term)）")
                        break
                    }
                }
            }
        }
        return parts.joined(separator: "；")
    }

    /// 658 空结果改词建议（纯函数，只依据扩展表，不查语料、不生成新词）：
    /// 多词时先建议逐词单独搜（解除 AND 过严），再给各词的扩展词；
    /// 未知词若包含已知入口词或被其包含，建议改用该入口词。去重保序，上限 6 个。
    static func suggestions(for query: String) -> [String] {
        let queryTerms = terms(in: query)
        var candidates: [String] = []
        if queryTerms.count > 1 { candidates += queryTerms }
        for term in queryTerms { candidates += synonyms[term] ?? [] }
        for term in queryTerms where synonyms[term] == nil {
            for key in synonyms.keys.sorted() where term.contains(key) || key.contains(term) {
                candidates.append(key)
            }
        }
        var seen: Set<String> = []
        return candidates.filter { candidate in
            !(queryTerms.count == 1 && candidate == queryTerms[0]) && seen.insert(candidate).inserted
        }.prefix(6).map { $0 }
    }

    // MARK: 658 高亮 / 最近搜索 / 来源筛选（纯函数）

    struct HighlightSegment: Equatable {
        let text: String
        let highlighted: Bool
    }

    /// 把原文按命中词（原词＋扩展词，长词优先）切段供高亮渲染；
    /// 拼接各段恒等于原文，不增删字。无命中返回单段未高亮。
    static func highlightSegments(_ text: String, query: String) -> [HighlightSegment] {
        let needles = expandedTerms(terms(in: query))
            .filter { !$0.isEmpty }
            .sorted { $0.count > $1.count }
        guard !needles.isEmpty, !text.isEmpty else {
            return text.isEmpty ? [] : [HighlightSegment(text: text, highlighted: false)]
        }
        var segments: [HighlightSegment] = []
        var rest = Substring(text)
        while !rest.isEmpty {
            var best: (range: Range<Substring.Index>, needle: String)?
            for needle in needles {
                if let r = rest.range(of: needle),
                   best == nil || r.lowerBound < best!.range.lowerBound
                    || (r.lowerBound == best!.range.lowerBound && needle.count > best!.needle.count) {
                    best = (r, needle)
                }
            }
            guard let hit = best else {
                segments.append(HighlightSegment(text: String(rest), highlighted: false))
                break
            }
            if hit.range.lowerBound > rest.startIndex {
                segments.append(HighlightSegment(
                    text: String(rest[..<hit.range.lowerBound]), highlighted: false))
            }
            segments.append(HighlightSegment(text: String(rest[hit.range]), highlighted: true))
            rest = rest[hit.range.upperBound...]
        }
        return segments
    }

    /// 最近搜索更新：新词置顶、去重、封顶 8；空词不记。只存检索词本身。
    static func updatedRecentSearches(_ recent: [String], adding query: String,
                                      limit: Int = 8) -> [String] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return recent }
        return Array(([q] + recent.filter { $0 != q }).prefix(limit))
    }

    // MARK: 659 收藏 / 导出文本（纯函数）

    /// 收藏切换：已收藏则移除，未收藏则置顶；封顶 50，只存条目 id。
    static func toggledFavorites(_ favorites: [String], id: String,
                                 limit: Int = 50) -> [String] {
        if favorites.contains(id) { return favorites.filter { $0 != id } }
        return Array(([id] + favorites).prefix(limit))
    }

    /// 检索结果纯文本导出：出处/原文/白话/校勘分列，不加解读。
    static func exportText(query: String, entries: [ClassicEvidenceEntry],
                           totalCount: Int) -> String {
        var lines = ["离线古籍检索导出", "检索词：" + query,
                     "命中共 \(totalCount) 条，导出 \(entries.count) 条",
                     "原文、既有白话与校勘分开列示；文本相关性不代表规则适用。"]
        for entry in entries {
            lines += ["", "\(entry.book) · \(entry.chapter) · 第\(entry.lineNumber)句",
                      "出处：" + entry.source, "原文：" + entry.original,
                      "既有白话：" + entry.paraphrase,
                      "校勘：" + (entry.note.isEmpty ? "本库未记录异文" : entry.note)]
        }
        return lines.joined(separator: "\n")
    }

    // MARK: 660 收藏导出 / 阅读历史（纯函数）

    /// 收藏导出文本：按收藏顺序（新收藏在前）列条目；收藏 id 在语料中
    /// 找不到的跳过并计数明示，不补造。只含既有字段。
    static func favoritesExportText(favoriteIDs: [String],
                                    entries: [ClassicEvidenceEntry]) -> String {
        let byID = Dictionary(entries.map { ($0.id, $0) },
                              uniquingKeysWith: { first, _ in first })
        let found = favoriteIDs.compactMap { byID[$0] }
        var lines = ["离线古籍收藏导出",
                     "收藏共 \(favoriteIDs.count) 条，导出 \(found.count) 条"
                     + (found.count < favoriteIDs.count
                        ? "（\(favoriteIDs.count - found.count) 条不在当前本地库，未导出）" : ""),
                     "原文、既有白话与校勘分开列示；收藏只表示标记，不代表规则适用。"]
        for entry in found {
            lines += ["", "\(entry.book) · \(entry.chapter) · 第\(entry.lineNumber)句",
                      "出处：" + entry.source, "原文：" + entry.original,
                      "既有白话：" + entry.paraphrase,
                      "校勘：" + (entry.note.isEmpty ? "本库未记录异文" : entry.note)]
        }
        return lines.joined(separator: "\n")
    }

    /// 阅读历史更新：新读置顶、去重、封顶 20；只存条目 id。
    static func updatedReadingHistory(_ history: [String], adding id: String,
                                      limit: Int = 20) -> [String] {
        guard !id.isEmpty else { return history }
        return Array(([id] + history.filter { $0 != id }).prefix(limit))
    }

    // MARK: 661 未读收藏 / 阅读导出（纯函数）

    /// 收藏中尚未记为已读的 id（保收藏序）。只比对 id，不查语料。
    static func unreadFavoriteIDs(favoriteIDs: [String],
                                  readingIDs: [String]) -> [String] {
        let read = Set(readingIDs)
        return favoriteIDs.filter { !read.contains($0) }
    }

    /// 阅读历史导出文本：按最近阅读序（新读在前）列条目；
    /// 不在当前库的跳过并计数明示，不补造。只含既有字段。
    static func readingExportText(readingIDs: [String],
                                  entries: [ClassicEvidenceEntry]) -> String {
        let byID = Dictionary(entries.map { ($0.id, $0) },
                              uniquingKeysWith: { first, _ in first })
        let found = readingIDs.compactMap { byID[$0] }
        var lines = ["离线古籍阅读记录导出",
                     "最近阅读共 \(readingIDs.count) 条，导出 \(found.count) 条"
                     + (found.count < readingIDs.count
                        ? "（\(readingIDs.count - found.count) 条不在当前本地库，未导出）" : ""),
                     "原文、既有白话与校勘分开列示；已读只表示标记，不代表规则适用。"]
        for entry in found {
            lines += ["", "\(entry.book) · \(entry.chapter) · 第\(entry.lineNumber)句",
                      "出处：" + entry.source, "原文：" + entry.original,
                      "既有白话：" + entry.paraphrase,
                      "校勘：" + (entry.note.isEmpty ? "本库未记录异文" : entry.note)]
        }
        return lines.joined(separator: "\n")
    }

    // MARK: 662 按书目计数（纯函数）

    /// 条目按书目计数（保首次出现序）；只数既有条目，不查语料外书目。
    static func bookCounts(in entries: [ClassicEvidenceEntry]) -> [(String, Int)] {
        var order: [String] = []
        var counts: [String: Int] = [:]
        for entry in entries {
            if counts[entry.book] == nil { order.append(entry.book) }
            counts[entry.book, default: 0] += 1
        }
        return order.map { ($0, counts[$0] ?? 0) }
    }

    /// 结果中出现的书目（保首次出现序），供来源筛选胶囊。
    static func books(in entries: [ClassicEvidenceEntry]) -> [String] {
        var seen: Set<String> = []
        return entries.map(\.book).filter { seen.insert($0).inserted }
    }

    private static func normalized(_ value: String) -> String {
        value.precomposedStringWithCanonicalMapping
            .folding(options: [.caseInsensitive, .widthInsensitive], locale: Locale(identifier: "zh_CN"))
    }

    static func search(_ query: String, entries: [ClassicEvidenceEntry], limit: Int = 12) -> [ClassicEvidenceEntry] {
        searchDetailed(query, entries: entries, limit: limit).entries
    }

    static func searchDetailed(_ query: String, entries: [ClassicEvidenceEntry], limit: Int = 12) -> ClassicSearchOutcome {
        guard limit > 0, query.utf8.count <= 512,
              Set(entries.map(\.id)).count == entries.count else {
            return ClassicSearchOutcome(entries: [], totalCount: 0)
        }
        let queryTerms = terms(in: query)
        guard !queryTerms.isEmpty, queryTerms.count <= 8 else {
            return ClassicSearchOutcome(entries: [], totalCount: 0)
        }
        let phrase = queryTerms.count == 1 ? queryTerms[0] : normalized(query).trimmingCharacters(in: .whitespacesAndNewlines)
        var ranked: [(entry: ClassicEvidenceEntry, score: Int)] = []
        for entry in entries {
            let fields = normalizedFields(entry)
            var score = fields[0].contains(phrase) ? phraseBonus : 0
            var allMatched = true
            for term in queryTerms {
                // 658：取原词与各扩展词中得分最高者（旧版取第一个命中的变体，
                // 原词只命中校勘时会被扩展词的原文命中反超却仍按低分计）。
                var best = 0
                for variant in [term] + (synonyms[term] ?? []) {
                    var points = 0
                    for (index, weight) in fieldWeights.enumerated() where fields[index].contains(variant) {
                        points += weight.points
                    }
                    if variant != term, points > 0 { points = max(1, points / 2) }
                    best = max(best, points)
                }
                guard best > 0 else { allMatched = false; break }
                score += best
            }
            if allMatched { ranked.append((entry, score)) }
        }
        ranked.sort { lhs, rhs in
            if lhs.score != rhs.score { return lhs.score > rhs.score }
            return lhs.entry.id < rhs.entry.id
        }
        return ClassicSearchOutcome(
            entries: Array(ranked.prefix(min(limit, 24)).map(\.entry)),
            totalCount: ranked.count)
    }
}
