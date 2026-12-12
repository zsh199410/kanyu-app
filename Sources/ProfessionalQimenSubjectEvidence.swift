import Foundation

enum ProfessionalQimenSubject: String, CaseIterable, Identifiable {
    case wealth = "求财", marriage = "婚姻", travel = "出行", career = "求官"
    case lost = "失物", exam = "考试", dispute = "官司"
    var id: String { rawValue }
}

enum ProfessionalQimenSubjectEvidence {
    struct Marker {
        let name: String
        let matches: (Int, QimenEngine.Palace, QimenEngine.Chart) -> Bool
    }

    /// Map only the existing QimenGlossary references to actual native fields.
    /// A stem may occur in several layers: keep every matching location, not a guessed use-god.
    static func markers(_ subject: ProfessionalQimenSubject) -> [Marker] {
        func door(_ d: String) -> Marker { Marker(name: d + "门", matches: { _, p, _ in p.door == d }) }
        func god(_ g: String) -> Marker { Marker(name: g, matches: { _, p, _ in p.god == g }) }
        func stem(_ s: String) -> Marker {
            Marker(name: s + " · 干层候选", matches: { _, p, _ in
                p.diStem == s || p.tianStem == s || p.hostedTianStem == s
            })
        }
        let envoy = Marker(name: "值使", matches: { n, _, ch in n == ch.zhiShiPalace })
        let chief = Marker(name: "值符", matches: { n, _, ch in n == ch.zhiFuPalace })
        switch subject {
        case .wealth: return [door("生"), stem("戊")]
        case .marriage: return [stem("乙"), stem("庚"), god("六合")]
        case .travel: return [envoy, god("九天")]
        case .career: return [door("开"), chief]
        case .lost: return [god("玄武"), envoy]
        case .exam: return [door("景"), stem("丁")]
        case .dispute: return [door("惊"), god("白虎")]
        }
    }

    static func facts(subject: ProfessionalQimenSubject, first: QimenEngine.Chart, second: QimenEngine.Chart) -> [LocalAIFact] {
        let glossary = QimenGlossary.yongShen.first { $0.0 == subject.rawValue }?.1 ?? "原速查未提供"
        var output: [LocalAIFact] = [.init(id: "subject_basis", title: subject.rawValue + " · 原用神速查",
            value: glossary + "\n仅定位原生字段，不作吉凶、医疗、投资或法律结论；干层候选不等同确定用神。")]
        func details(_ ch: QimenEngine.Chart, marker: Marker) -> String {
            var rows: [String] = []
            for n in 1...9 {
                guard let p = ch.palaces[n], marker.matches(n, p, ch) else { continue }
                var lines = ["\(n)宫", "地干：" + p.diStem, "天干：" + (p.tianStem ?? "—"),
                    "星：" + (p.star ?? "—"), "门：" + (p.door ?? "—"), "神：" + (p.god ?? "—"),
                    "寄干：" + (p.hostedTianStem ?? "—")]
                var flags: [String] = []
                if p.siHaiKong { flags.append("空亡") }
                if p.siHaiJiXing { flags.append("击刑") }
                if p.siHaiRuMu { flags.append("入墓") }
                if p.siHaiMenPo { flags.append("门迫") }
                lines.append("四害标记：" + (flags.isEmpty ? "原引擎未标记" : flags.joined(separator: "、")))
                for pattern in p.patterns {
                    lines.append("原格局：" + pattern.name + "（" + pattern.note + "）")
                }
                rows.append(lines.joined(separator: " · "))
            }
            return rows.isEmpty ? "原盘未定位" : rows.joined(separator: "\n")
        }
        for (i, marker) in markers(subject).enumerated() {
            let a = details(first, marker: marker)
            let b = details(second, marker: marker)
            output.append(.init(id: "subject_marker_\(i)", title: marker.name,
                value: "A：\n" + a + "\nB：\n" + b))
        }
        return output
    }
}
