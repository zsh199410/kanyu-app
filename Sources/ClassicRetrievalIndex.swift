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
            let original = normalized(entry.original)
            let chapter = normalized(entry.chapter)
            let book = normalized(entry.book)
            let paraphrase = normalized(entry.paraphrase)
            let note = normalized(entry.note)
            var score = original.contains(phrase) ? 30 : 0
            var allMatched = true
            for term in terms {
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
