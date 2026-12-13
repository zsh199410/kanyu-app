import Foundation

/// Reuses the existing interpret engine without writing verification history.
/// P1-01: structured presentation of pattern, favor/avoid, climate adjustment
/// and current fortune period, each with a plain-language guide. Native
/// conclusions and caveats stay verbatim; nothing is re-derived here.
enum ProfessionalBaziRuleEvidence {
    private struct Row {
        let nativeTitle: String
        let displayTitle: String
        let guide: String
    }
    private static let rows: [Row] = [
        .init(nativeTitle: "月令格局（候选）", displayTitle: "格局判定（候选）",
              guide: "大白话：先看出生月份定格局候选，再查本气有没有透到天干、成败条件如何；只作候选，不强行定一格。"),
        .init(nativeTitle: "喜忌（扶抑初判）", displayTitle: "喜忌五行（扶抑·调候·通关）",
              guide: "大白话：扶抑、调候、通关三路喜忌并列看；三路冲突时以调候为先，分歧不合并成单一结论。"),
        .init(nativeTitle: "喜忌（扶抑初判）", displayTitle: "调候用神",
              guide: "大白话：按出生月份寒暖燥湿查调候用神；查表命中与粗筛分开标注，未入表不补造。"),
        .init(nativeTitle: "命局风景", displayTitle: "命局风景（五行分布·通关）",
              guide: "大白话：五行哪行最重哪行最轻、两气相战有没有通关行，先看全盘气势再谈喜忌。"),
        .init(nativeTitle: "十神看点", displayTitle: "十神看点",
              guide: "大白话：十神哪一组最成势、透干有没有制化，看行事风格的主次。"),
        .init(nativeTitle: "岁运要点", displayTitle: "岁运（现行大运·流年）",
              guide: "大白话：现行大运主课题、本年流年与日支冲合、逐运喜忌标记；只列事实关联，不下吉凶断语。"),
    ]
    static func facts(chart: BaziChart) -> [LocalAIFact] {
        let items = InterpretEngine.interpret(chart: chart, verificationOwnerID: nil)
        var facts: [LocalAIFact] = []
        for (index, row) in rows.enumerated() {
            let matches = items.filter { $0.title == row.nativeTitle }
            guard matches.count == 1, let item = matches.first else {
                facts.append(.init(id: "native_rule_\(index)", title: row.displayTitle,
                                   value: row.guide + "\n原引擎未提供唯一条目，不补造结论。"))
                continue
            }
            var lines = [row.guide, "【结论】" + item.conclusion]
            for link in item.links {
                lines.append("【依据】" + link.text)
            }
            facts.append(.init(id: "native_rule_\(index)", title: row.displayTitle,
                               value: lines.joined(separator: "\n")))
        }
        return facts
    }
}
