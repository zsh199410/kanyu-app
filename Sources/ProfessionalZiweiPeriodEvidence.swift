import Foundation
import LunarSwift

/// Mirrors ZiweiYearView's native year/month inputs. No independent astrology prediction.
enum ProfessionalZiweiPeriodEvidence {
    enum Failure: Error { case invalidPeriod, invalidChart }
    static func facts(chart: ZiweiChart, year: Int, lunarMonth: Int) throws -> [LocalAIFact] {
        guard (1950...2100).contains(year), (1...12).contains(lunarMonth),
              chart.birthYear > 0, year >= chart.birthYear else { throw Failure.invalidPeriod }
        guard chart.palaces.count == 12, chart.palaces.map(\.branch) == Array(0..<12),
              (0..<12).contains(chart.birthYearBranch), (1...12).contains(chart.birthLunarMonth),
              (0..<12).contains(chart.birthHourBranch) else { throw Failure.invalidChart }
        let solar = Solar.fromYmdHms(year: year, month: 7, day: 1, hour: 12, minute: 0)
        let gan = solar.lunar.yearGanIndex
        let branch = solar.lunar.yearZhiIndex % 12
        let stem = String(ZiweiCore.TG[gan % 10])
        let age = year - chart.birthYear + 1
        let xiao = ZiweiCore.xiaoxian(birthYearBranch: chart.birthYearBranch, age: age, isMale: chart.isMale)
        let month = ZiweiCore.monthPalace(chart, year: year, lunarMonth: lunarMonth)
        let monthStem = String(ZiweiCore.TG[((gan % 5) * 2 + 2 + lunarMonth - 1) % 10])
        let names = ZiweiCore.yearNames(yearBranch: branch)
        guard chart.palaces.indices.contains(branch), chart.palaces.indices.contains(xiao),
              chart.palaces.indices.contains(month) else { throw Failure.invalidChart }

        let active = chart.palaces.filter { p in
            guard p.decadal.count == 2 else { return false }
            return p.decadal[0] <= age && age <= p.decadal[1]
        }
        let decade = active.count == 1
            ? active[0].name + " · " + active[0].decadal.map(String.init).joined(separator: "–") + "岁"
            : "原生大限无唯一匹配，不推断"
        var rows: [LocalAIFact] = [
            .init(id: "period_guide", title: "限运导读（大限·流年·流月）",
                value: "大白话：大限管十年大方向，流年管这一年，流月管这个月；三层命宫落在哪、本命哪一宫被引动，逐层看。四化沿用原引擎口径（与紫微页同一套四化表），不混用其他流派结果；只列落点事实，不下吉凶断语。"),
            .init(id: "period_age", title: "限运年份及虚岁", value: "\(year) \(stem)\(ZiweiCore.DZ[branch]) · 虚岁 \(age)（原引擎公历年差口径）"),
            .init(id: "period_decade", title: "本年大限宫", value: decade),
            .init(id: "period_year", title: "流年命宫", value: chart.palaces[branch].name),
            .init(id: "period_xiao", title: "小限宫", value: chart.palaces[xiao].name),
            .init(id: "period_month", title: "斗君流月命宫", value: "农历\(lunarMonth)月 · " + chart.palaces[month].name)
        ]
        for (prefix, label, s) in [("annual", "流年", stem), ("monthly", "流月", monthStem)] {
            let mutations = ZiweiCore.mutagens(ofStem: s)
            for m in mutations {
                let target = ZiweiCore.palaceOf(chart, star: m.star)?.name ?? "原引擎未定位"
                rows.append(.init(id: "period_\(prefix)_\(m.kind)", title: label + "化" + m.kind,
                                  value: m.star + " → " + target))
            }
        }
        if active.count == 1, let decadePalace = active.first {
            for m in ZiweiCore.mutagens(ofStem: decadePalace.stem) {
                let target = ZiweiCore.palaceOf(chart, star: m.star)?.name ?? "原引擎未定位"
                rows.append(.init(id: "period_decade_\(m.kind)", title: "大限化" + m.kind,
                                  value: decadePalace.stem + "干 · " + m.star + " → " + target))
            }
            let relation: String
            if branch == decadePalace.branch { relation = "流年命宫与大限宫同宫（本命" + decadePalace.name + "）" }
            else if abs(branch - decadePalace.branch) == 6 { relation = "流年命宫冲大限宫（流年落本命" + chart.palaces[branch].name + "，对宫为大限" + decadePalace.name + "）" }
            else { relation = "流年命宫落本命" + chart.palaces[branch].name + "，与大限宫（本命" + decadePalace.name + "）非同宫非对冲" }
            rows.append(.init(id: "period_overlap", title: "限运叠加（大限×流年）", value: relation))
        } else {
            rows.append(.init(id: "period_overlap", title: "限运叠加（大限×流年）",
                              value: "原生大限无唯一匹配，大限四化与叠加关系不推断。"))
        }
        for b in 0..<12 {
            rows.append(.init(id: "period_map_\(b)", title: "流年宫名对照 · " + String(ZiweiCore.DZ[b]),
                              value: (names[b] ?? "未提供") + " → 本命" + chart.palaces[b].name))
        }
        return rows
    }
}
