import Foundation

/// Reuses the existing interpret engine without writing verification history.
/// The display keeps native conclusions and their caveats together.
enum ProfessionalBaziRuleEvidence {
    static func facts(chart: BaziChart) -> [LocalAIFact] {
        let titles = ["月令格局（候选）", "喜忌（扶抑初判）", "命局风景", "岁运要点"]
        let items = InterpretEngine.interpret(chart: chart, verificationOwnerID: nil)
        var facts: [LocalAIFact] = []
        for (index, title) in titles.enumerated() {
            let matches = items.filter { $0.title == title }
            guard matches.count == 1, let item = matches.first else {
                facts.append(.init(id: "native_rule_\(index)", title: title, value: "原引擎未提供唯一条目，不补造结论。"))
                continue
            }
            var lines = [item.conclusion]
            for link in item.links {
                lines.append(link.label + "：" + link.text)
            }
            facts.append(.init(id: "native_rule_\(index)", title: title, value: lines.joined(separator: "\n")))
        }
        return facts
    }
}
