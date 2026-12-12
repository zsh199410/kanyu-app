import Foundation

/// Source-based topic organization, not a new fortune prediction algorithm.
enum ThreeTopicAnalysis {
    enum Topic: String, CaseIterable, Identifiable {
        case overview = "综合", career = "事业", wealth = "财运", relationships = "关系", timing = "岁运与事项"
        var id: String { rawValue }
        var natalPalaces: [String] {
            switch self {
            case .overview: return ["命宫", "身宫"]
            case .career: return ["官禄宫", "命宫", "迁移宫"]
            case .wealth: return ["财帛宫", "田宅宫", "命宫"]
            case .relationships: return ["夫妻宫", "福德宫", "命宫"]
            case .timing: return ["命宫", "迁移宫"]
            }
        }
        var crossTitle: String? {
            switch self {
            case .career: return "事业"
            case .wealth: return "财运"
            case .relationships: return "婚姻"
            default: return nil
            }
        }
        var baziIDs: [String] {
            switch self {
            case .overview: return ["pillars", "day_master", "ten_gods", "hidden_stems"]
            case .career, .wealth, .relationships: return ["day_master", "ten_gods", "hidden_ten_gods", "pillars"]
            case .timing: return ["start", "direction", "decades", "pillars"]
            }
        }
    }
    struct Fact: Equatable, Identifiable {
        let id: String
        let title: String
        let value: String
    }
    struct Section: Equatable, Identifiable {
        let id: String
        let title: String
        let receipt: String
        let facts: [Fact]
    }
    static func organize(topic: Topic, bazi: [Fact], ziwei: [Fact], qimen: [Fact], cross: [Fact],
                         palace: Int?, receipts: [String: String]) -> [Section]? {
        for rows in [bazi, ziwei, qimen, cross] {
            guard Set(rows.map(\.id)).count == rows.count else { return nil }
        }
        guard palace.map({ (1...9).contains($0) }) ?? true else { return nil }
        func pick(_ ids: [String], _ rows: [Fact]) -> [Fact] {
            ids.compactMap { id in rows.first { $0.id == id && !$0.value.isEmpty } }
        }
        let natal = pick(topic.baziIDs, bazi)
        var starRows = pick(["ming", "shen", "ju"], ziwei)
        for name in topic.natalPalaces {
            starRows += ziwei.filter { $0.id.hasPrefix("palace_") && ($0.title == name || $0.title == name + "宫") && !$0.value.isEmpty }
        }
        var eventRows = pick(["pillars", "ju", "jieqi", "zhifu", "zhishi"], qimen)
        if let palace { eventRows += pick(["palace_\(palace)"], qimen) }
        let dual = topic.crossTitle.map { title in
            cross.filter { [title + "·八字信号", title + "·紫微信号"].contains($0.title) && !$0.value.isEmpty }
        } ?? []
        return [Section(id: "bazi", title: "八字本命结构", receipt: receipts["bazi"] ?? "未提供口径", facts: natal),
                Section(id: "ziwei", title: "紫微相关宫位", receipt: receipts["ziwei"] ?? "未提供口径", facts: starRows),
                Section(id: "cross", title: "既有双术信号", receipt: receipts["cross"] ?? "未提供口径", facts: dual),
                Section(id: "qimen", title: "奇门事项时局", receipt: receipts["qimen"] ?? "未提供口径", facts: eventRows)]
    }
    static func balanced(_ sections: [Section], limit: Int = 16) -> [Fact] {
        guard limit > 0, Set(sections.map(\.id)).count == sections.count else { return [] }
        var result: [Fact] = []
        let depth = sections.map { $0.facts.count }.max() ?? 0
        for i in 0..<depth {
            for section in sections where section.facts.indices.contains(i) {
                let fact = section.facts[i]
                result.append(Fact(id: section.id + "_" + fact.id, title: section.title + " · " + fact.title, value: fact.value))
                if result.count == limit { return result }
            }
        }
        return result
    }
}
