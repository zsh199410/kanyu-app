import Foundation

/// Retrieval over existing source text. No inference of applicability or predictive accuracy.
enum ProfessionalClassicsFusion {
    struct Bundle: Equatable {
        let query: String
        let chartFacts: [LocalAIFact]
        let citations: [ClassicEvidenceEntry]

        // Keep sources distinct and alternate them before the existing prompt budget.
        var modelFacts: [LocalAIFact] {
            let chart = chartFacts.enumerated().map { i, fact in
                LocalAIFact(id: "chart_\(i)", title: "盘面 · " + fact.title, value: fact.value)
            }
            let classics = citations.enumerated().map { i, entry in
                LocalAIFact(id: "classic_\(i)", title: "古籍 · " + entry.book + " · " + entry.chapter + " · 第\(entry.lineNumber)句",
                            value: entry.original)
            }
            var rows: [LocalAIFact] = []
            for i in 0..<max(chart.count, classics.count) {
                if i < chart.count { rows.append(chart[i]) }
                if i < classics.count { rows.append(classics[i]) }
            }
            return rows
        }

        func report(title: String, receipt: String, corpusVersion: String) -> String {
            var lines = [title + " · 古籍联合研读", "本地库版本：" + corpusVersion,
                         "检索词：" + query,
                         "原生盘面与古籍检索分别列示。命中仅说明文字相关，不证明规则适用、吉凶或预测有效性。",
                         "", "【原生盘面与计算口径】", receipt, "", "【本次参与模型取证的盘面资料】"]
            for (i, fact) in chartFacts.enumerated() {
                lines.append("chart_\(i) · " + fact.title + "：" + fact.value)
            }
            lines.append("")
            lines.append("【本地古籍检索结果】")
            if citations.isEmpty { lines.append("本地库未命中，不补造引文。") }
            for (i, entry) in citations.enumerated() {
                lines.append("classic_\(i) · " + entry.book + " · " + entry.chapter + " · 第\(entry.lineNumber)句")
                lines.append("原始条目：" + entry.id)
                lines.append("出处：" + entry.source)
                lines.append("原文：" + entry.original)
                lines.append("既有白话：" + entry.paraphrase)
                lines.append("校勘：" + (entry.note.isEmpty ? "本库未记录异文" : entry.note))
                lines.append("来源：" + entry.sourceURL)
            }
            return lines.joined(separator: "\n")
        }
    }

    static func prepare(query: String, facts: [LocalAIFact], corpus: [ClassicEvidenceEntry]) -> Bundle? {
        let keyword = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !keyword.isEmpty, keyword.utf8.count <= 512, !facts.isEmpty,
              Set(facts.map(\.id)).count == facts.count,
              Set(corpus.map(\.id)).count == corpus.count else { return nil }
        let separators = CharacterSet.whitespacesAndNewlines.union(.punctuationCharacters).union(.symbols)
        let terms = Set(keyword.components(separatedBy: separators).filter { !$0.isEmpty })
        guard (1...8).contains(terms.count) else { return nil }
        let citations = ClassicRetrievalIndex.search(keyword, entries: corpus, limit: 8)
        return Bundle(query: keyword, chartFacts: Array(facts.prefix(8)), citations: citations)
    }
}
