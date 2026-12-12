import Foundation

/// Audits the scope and completeness of actual traditional-engine evidence.
/// The audit never infers event probabilities, alignment of fortune, or a new prediction.
enum ThreeScopeAudit {
    enum State: String, Equatable {
        case present = "资料齐备"
        case partial = "资料不全"
        case unavailable = "缺少资料"
        case notApplicable = "不适用"
        case separate = "独立时域"
        case invalid = "资料校验失败"
    }
    struct Row: Identifiable, Equatable {
        let id: String
        let title: String
        let state: State
        let detail: String
        let evidenceIDs: [String]
    }

    static func inspect(topic: ThreeTopicAnalysis.Topic, palace: Int?,
                        sections: [ThreeTopicAnalysis.Section]) -> [Row] {
        typealias A = ThreeTopicAnalysis
        func invalid() -> [Row] {
            [.init(id: "invalid", title: "资料校验", state: .invalid,
                   detail: "来源重复、缺失或指定宫位超限；不输出综合结论。", evidenceIDs: [])]
        }
        let expected = Set(["bazi", "ziwei", "cross", "qimen"])
        guard sections.count == expected.count, Set(sections.map(\.id)) == expected,
              palace.map({ (1...9).contains($0) }) ?? true else { return invalid() }
        for section in sections {
            guard Set(section.facts.map(\.id)).count == section.facts.count else { return invalid() }
        }
        let byID = Dictionary(uniqueKeysWithValues: sections.map { ($0.id, $0) })
        guard let b = byID["bazi"], let z = byID["ziwei"], let c = byID["cross"], let q = byID["qimen"] else { return invalid() }
        func usable(_ section: A.Section) -> [A.Fact] {
            section.facts.filter { !$0.value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        }
        func refs(_ section: A.Section, _ facts: [A.Fact]) -> [String] {
            facts.map { section.id + "_" + $0.id }
        }
        func required(_ section: A.Section, _ ids: [String], title: String) -> Row {
            let rows = usable(section).filter { ids.contains($0.id) }
            let missing = ids.filter { id in !rows.contains { $0.id == id } }
            let hasReceipt = !section.receipt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
                section.receipt != "未提供口径"
            let state: State = rows.isEmpty ? .unavailable : (missing.isEmpty && hasReceipt ? .present : .partial)
            var detail = "已取得 \(rows.count)/\(ids.count) 项本主题字段。"
            if !missing.isEmpty { detail += " 缺少：" + missing.joined(separator: "、") }
            if !hasReceipt { detail += " 缺少计算口径。" }
            return Row(id: section.id, title: title, state: state, detail: detail, evidenceIDs: refs(section, rows))
        }
        let bazi = required(b, topic.baziIDs, title: "八字本命依据")
        let zRows = usable(z)
        let mainIDs = ["ming", "shen", "ju"]
        // The actual native adapter uses p.name + "宫"; preserve this exact naming.
        let expectedPalaces = topic.natalPalaces.filter { $0 != "身宫" }
        let missingNames = expectedPalaces.filter { name in
            !zRows.contains { $0.id.hasPrefix("palace_") && ($0.title == name || $0.title == name + "宫") }
        }
        let missingBase = mainIDs.filter { id in !zRows.contains { $0.id == id } }
        let zState: State = zRows.isEmpty ? .unavailable :
            (missingNames.isEmpty && missingBase.isEmpty && z.receipt != "未提供口径" && !z.receipt.isEmpty ? .present : .partial)
        var zDetail = "相关本命宫位：" + (expectedPalaces.isEmpty ? "无指定" : expectedPalaces.joined(separator: "、"))
        if !missingNames.isEmpty { zDetail += "；缺少宫位：" + missingNames.joined(separator: "、") }
        if !missingBase.isEmpty { zDetail += "；缺少基础字段：" + missingBase.joined(separator: "、") }
        if z.receipt.isEmpty || z.receipt == "未提供口径" { zDetail += "；缺少计算口径" }
        let ziwei = Row(id: "ziwei", title: "紫微本命依据", state: zState,
                         detail: zDetail, evidenceIDs: refs(z, zRows))
        let dual: Row
        if let subject = topic.crossTitle {
            let bRows = usable(c).filter { $0.title == subject + "·八字信号" && $0.id.hasPrefix("cross_bazi_") }
            let zRows = usable(c).filter { $0.title == subject + "·紫微信号" && $0.id.hasPrefix("cross_ziwei_") }
            let samePair = bRows.count == 1 && zRows.count == 1 &&
                bRows[0].id.dropFirst("cross_bazi_".count) == zRows[0].id.dropFirst("cross_ziwei_".count)
            let complete = samePair && !c.receipt.isEmpty && c.receipt != "尚无双术资料" && c.receipt != "未提供口径"
            dual = Row(id: "cross", title: "既有双术信号配对",
                       state: complete ? .present : (bRows.isEmpty && zRows.isEmpty ? .unavailable : .partial),
                       detail: complete ? "原引擎同一主题的八字与紫微信号均存在；未证明同向或应验。" :
                        "缺少同一主题的完整成对信号或计算口径；不补造双术结论。",
                       evidenceIDs: refs(c, bRows + zRows))
        } else {
            dual = Row(id: "cross", title: "既有双术信号配对", state: .notApplicable,
                       detail: "此主题没有指定的原生双术信号，不强行套用其他主题。", evidenceIDs: [])
        }
        var qIDs = ["pillars", "ju", "jieqi", "zhifu", "zhishi"]
        if let palace { qIDs.append("palace_\(palace)") }
        let event = required(q, qIDs, title: "奇门事项盘依据")
        let scope = Row(id: "scope", title: "三术时域限制", state: .separate,
                        detail: "八字、紫微为本命；奇门为所选事项时刻。即使资料齐备，也不能据此判断吉凶同向、量化应验或保证结果。" +
                        (palace == nil ? " 尚未人工指定奇门宫位。" : " 奇门宫位为人工指定，不等于已经确定用神。"),
                        evidenceIDs: [])
        return [bazi, ziwei, dual, event, scope]
    }
}
