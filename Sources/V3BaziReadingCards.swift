import SwiftUI

/// Presentation snapshot of existing engine output, scoped to the selected
/// Person. No alternate strength/element algorithm and no invented chart data.
struct V3BaziReadingSnapshot {
    struct Action: Identifiable {
        let id: String
        let title: String
        let step: String
        let reference: String
        let fullReference: String
    }
    struct Detail {
        let title: String
        let lines: [String]
        let evidence: [String]
    }

    let dayMaster: String
    let level: String
    let support: String
    let supportFraction: Double
    let direction: String
    let plainStrength: String
    let strengthEvidence: String
    let coreItems: [InterpretItem]
    let actions: [Action]
    let improvement: String

    init(chart: BaziChart, personID: UUID) {
        let items = InterpretEngine.interpret(chart: chart, verificationOwnerID: "person:\(personID.uuidString)")
        let xj = InterpretEngine.posterXiJi(chart: chart)
        let names = ["木", "火", "土", "金", "水"]
        let element = chart.rizhu.first.flatMap { BaziTables.wx[$0]?.0 } ?? ""
        dayMaster = "日主 " + chart.rizhu + element
        level = "身势 " + xj.level + "（初判）"
        support = "同党约 " + String(format: "%.0f", xj.tongDang) + "%"
        supportFraction = min(1.0, max(0.0, Double(xj.tongDang) / 100.0))
        let favored = xj.xi.compactMap { names.indices.contains($0) ? names[$0] : nil }.joined(separator: "、")
        direction = "喜用方向 " + (favored.isEmpty ? "不预设固定喜忌" : favored)
        switch xj.level {
        case "偏强": plainStrength = "生扶日主的力量较多；强弱用于取用参考，不是好坏评分。"
        case "偏弱": plainStrength = "生扶日主的力量较少；强弱用于取用参考，不是好坏评分。"
        default: plainStrength = "生扶与其他力量接近，不宜预设固定喜忌。"
        }
        let strength = items.first { $0.title == "喜忌（扶抑初判）" }
        strengthEvidence = ([strength?.conclusion ?? "原有喜忌解读暂不可用。"] +
            (strength?.links.map { $0.label + "：" + $0.text } ?? [])).joined(separator: "\n")
        coreItems = ["命局风景", "月令格局（候选）", "十神看点", "岁运要点"].compactMap { title in
            items.first { $0.title == title }
        }
        func conclusion(_ title: String) -> String {
            items.first { $0.title == title }?.conclusion ?? ""
        }
        func excerpt(_ value: String) -> String {
            guard !value.isEmpty else { return "原有解读暂不可用。" }
            if let end = value.firstIndex(of: "。"), value.distance(from: value.startIndex, to: end) < 100 {
                return String(value[...end])
            }
            if value.count > 100 { return String(value.prefix(100)) + "…（详见明细）" }
            return value
        }
        improvement = conclusion("如何化解（破局调理）")
        // The practical steps are the existing V3ImprovementPage checklist.
        // Chart-dependent references are verbatim excerpts of existing engine items.
        let environment = conclusion("适合方位")
        let career = conclusion("事业方向")
        let relationship = conclusion("婚姻感情")
        actions = [
            Action(id: "bazi.balance", title: "五行调和", step: "五行文化参考",
                   reference: direction + "（预测单口径，调候优先）", fullReference: strengthEvidence),
            Action(id: "bazi.environment", title: "环境布局", step: "检查居家采光、通风与通道",
                   reference: excerpt(environment), fullReference: environment),
            Action(id: "bazi.career", title: "事业提升", step: "把事业目标拆成可执行的小步骤",
                   reference: excerpt(career), fullReference: career),
            Action(id: "bazi.relationship", title: "关系改善", step: "与家人确认沟通时间和边界",
                   reference: excerpt(relationship), fullReference: relationship)
        ]
    }

    var strengthLines: [String] { [dayMaster, level, support, direction, plainStrength, "喜用按既有预测单口径（调候优先）；属传统文化初判。"] }

    func detail(for id: String) -> Detail? {
        if id == "bazi.strength" || id == "bazi.favorable" {
            return Detail(title: id == "bazi.strength" ? "日主强弱" : "用神喜忌",
                          lines: strengthLines, evidence: [strengthEvidence])
        }
        if let action = actions.first(where: { $0.id == id }) {
            return Detail(title: action.title, lines: [action.step, action.reference],
                          evidence: [action.fullReference].filter { !$0.isEmpty })
        }
        if id == "bazi.improvement" {
            return Detail(title: "更多化解改善",
                          lines: actions.flatMap { [$0.title, $0.step, $0.reference] },
                          evidence: [improvement].filter { !$0.isEmpty })
        }
        return nil
    }
}

struct V3BaziStrengthCard: View {
    let reading: V3BaziReadingSnapshot
    var body: some View {
        V3Panel {
            VStack(alignment: .leading, spacing: 7) {
                Text("身强分析").font(V5Typography.song(.headline, emphasis: true))
                    .accessibilityAddTraits(.isHeader).accessibilityIdentifier("locked.bazi.strength.card.heading")
                Text(reading.dayMaster).font(V5Typography.song(.subheadline, emphasis: true))
                    .accessibilityIdentifier("locked.bazi.strength.card.daymaster")
                Text(reading.level).font(.subheadline.weight(.semibold))
                    .accessibilityIdentifier("locked.bazi.strength.card.level")
                ProgressView(value: reading.supportFraction)
                    .tint(V3OrnamentPalette.jade)
                    .accessibilityLabel("既有引擎同党比例")
                    .accessibilityValue(reading.support)
                Text(reading.support).font(.caption).monospacedDigit()
                Text(reading.direction).font(.subheadline.weight(.medium))
                    .accessibilityIdentifier("locked.bazi.strength.card.direction")
                Text(reading.plainStrength).font(.caption)
                Text("预测单喜用口径 · 调候优先").font(.caption2)
            }
            .foregroundStyle(V3Module.bazi.ink)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 5).padding(.vertical, 3)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct V3BaziCoreReadingCard: View {
    let reading: V3BaziReadingSnapshot
    var professional: Bool = true
    var body: some View {
        V3Panel {
            VStack(alignment: .leading, spacing: 12) {
                Text("命局解读").font(V5Typography.song(.headline, emphasis: true))
                    .accessibilityAddTraits(.isHeader).accessibilityIdentifier("locked.bazi.core.card.heading")
                Text(professional ? "专业依据 · 原有解读引擎" : "简明显示 · 原有结论与日常理解").font(.caption)
                if !professional { Text(reading.plainStrength).font(.subheadline) }
                if reading.coreItems.isEmpty {
                    Text("暂无可展示的原有解读。").font(.subheadline)
                }
                ForEach(Array(reading.coreItems.enumerated()), id: \.offset) { index, item in
                    VStack(alignment: .leading, spacing: 5) {
                        Text(item.title).font(.subheadline.weight(.semibold))
                        Text(item.conclusion).font(.subheadline)
                            .accessibilityIdentifier("locked.bazi.core.card.item.\(index)")
                        if professional, let fact = item.links.first(where: { $0.label == "盘面" }) {
                            Text("依据：" + fact.text).font(.caption)
                        }
                    }
                }
            }
            .foregroundStyle(V3Module.bazi.ink)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 15).padding(.vertical, 5)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct V3BaziActionsCard: View {
    let reading: V3BaziReadingSnapshot
    @State private var checked: Set<String> = []
    var body: some View {
        V3Panel {
            VStack(alignment: .leading, spacing: 12) {
                Text("化解改善 · 行动清单").font(V5Typography.song(.headline, emphasis: true))
                    .accessibilityAddTraits(.isHeader).accessibilityIdentifier("locked.bazi.actions.card.heading")
                Text("现实行动与传统文化参考分开呈现；不保证改运、消灾、治病或获利。").font(.caption)
                ForEach(reading.actions) { action in
                    VStack(alignment: .leading, spacing: 6) {
                        Toggle(isOn: Binding(get: { checked.contains(action.id) }, set: { value in
                            if value { checked.insert(action.id) } else { checked.remove(action.id) }
                        })) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(action.title).font(.subheadline.weight(.semibold))
                                Text(action.step).font(.subheadline)
                            }
                        }
                        .tint(V3Module.bazi.ink)
                        .accessibilityIdentifier("locked.bazi.actions.card." + action.id)
                        Text("传统参考：" + action.reference).font(.caption)
                            .accessibilityIdentifier("locked.bazi.actions.reference." + action.id)
                        Divider()
                    }
                }
                Text("勾选仅记录当前会话，不表示建议已经执行或产生效果。").font(.caption2)
            }
            .foregroundStyle(V3Module.bazi.ink)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 15).padding(.vertical, 5)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct V3BaziReadingDetail: View {
    let detail: V3BaziReadingSnapshot.Detail
    var body: some View {
        V3Page(module: .bazi, scrollID: "locked.bazi.card.detail") {
            V3Panel {
                VStack(alignment: .leading, spacing: 10) {
                    Text(detail.title).font(V5Typography.song(.title3, emphasis: true))
                        .accessibilityIdentifier("locked.bazi.card.detail.heading")
                    ForEach(Array(detail.lines.enumerated()), id: \.offset) { index, line in
                        Text(line).font(.subheadline)
                            .accessibilityIdentifier("locked.bazi.card.detail.line.\(index)")
                    }
                    ForEach(Array(detail.evidence.enumerated()), id: \.offset) { _, evidence in
                        Text(evidence).font(.caption)
                    }
                    Text("传统文化参考，不作保证性预测。").font(.caption)
                }
                .foregroundStyle(V3Module.bazi.ink)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 15).padding(.vertical, 5)
            }
        }.navigationTitle(detail.title)
    }
}
