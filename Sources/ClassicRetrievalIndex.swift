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
    static let synonyms: [String: [String]] = [
        "调候": ["寒暖", "燥湿", "冬夏"],
        "格局": ["成格", "破格", "月令"],
        "用神": ["喜神", "忌神"],
        "喜忌": ["喜神", "忌神"],
        "四化": ["化禄", "化权", "化科", "化忌"],
        "飞星": ["玄空", "九宫"],
        "坐向": ["坐山", "向山"],
        "择吉": ["宜忌", "建除"],
    ]
    static func expandedTerms(_ terms: [String]) -> [String] {
        var all = terms
        for term in terms { all += synonyms[term] ?? [] }
        return Array(Set(all)).sorted()
    }
    static func hitFields(_ query: String, entry: ClassicEvidenceEntry) -> [String] {
        let terms = expandedTerms(normalized(query)
            .components(separatedBy: CharacterSet.whitespacesAndNewlines
                .union(.punctuationCharacters).union(.symbols))
            .filter { !$0.isEmpty })
        let names = ["原文", "篇名", "书名", "白话", "校勘"]
        return zip(names, normalizedFields(entry)).compactMap { name, value in
            terms.contains { value.contains($0) } ? name : nil
        }
    }
    private static func normalized(_ value: String) -> String {
        value.precomposedStringWithCanonicalMapping
            .folding(options: [.caseInsensitive, .widthInsensitive], locale: Locale(identifier: "zh_CN"))
    }

    static func search(_ query: String, entries: [ClassicEvidenceEntry], limit: Int = 12) -> [ClassicEvidenceEntry] {
        guard limit > 0, query.utf8.count <= 512,
              Set(entries.map(\.id)).count == entries.count else { return [] }
        let separators = CharacterSet.whitespacesAndNewlines.union(.punctuationCharacters).union(.symbols)
        let terms = Array(Set(normalized(query).components(separatedBy: separators).filter { !$0.isEmpty })).sorted()
        guard !terms.isEmpty, terms.count <= 8 else { return [] }
        let phrase = terms.count == 1 ? terms[0] : normalized(query).trimmingCharacters(in: .whitespacesAndNewlines)
        var ranked: [(entry: ClassicEvidenceEntry, score: Int)] = []
        for entry in entries {
            let f = normalizedFields(entry)
            let original = f[0], chapter = f[1], book = f[2], paraphrase = f[3], note = f[4]
            var score = original.contains(phrase) ? 30 : 0
            var allMatched = true
            for term in terms {
                let variants = [term] + (synonyms[term] ?? [])
                let term = variants.first { v in
                    original.contains(v) || chapter.contains(v) || book.contains(v)
                        || paraphrase.contains(v) || note.contains(v)
                } ?? term
                let points = (original.contains(term) ? 16 : 0)
                    + (chapter.contains(term) ? 8 : 0)
                    + (book.contains(term) ? 4 : 0)
                    + (paraphrase.contains(term) ? 3 : 0)
                    + (note.contains(term) ? 1 : 0)
                guard points > 0 else { allMatched = false; break }
                score += points
            }
            if allMatched { ranked.append((entry, score)) }
        }
        ranked.sort { lhs, rhs in
            if lhs.score != rhs.score { return lhs.score > rhs.score }
            return lhs.entry.id < rhs.entry.id
        }
        return Array(ranked.prefix(min(limit, 24)).map(\.entry))
    }
}
