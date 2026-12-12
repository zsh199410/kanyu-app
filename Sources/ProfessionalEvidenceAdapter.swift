import Foundation
import KanyuBaziEvidenceKit
import KanyuZiweiEvidence
import KanyuQimenEvidence
import KanyuSiteDateEvidenceKit

/// Bridges already-computed native results. No additional divination rules or automatic persistence.
enum ProfessionalEvidenceAdapter {
    static func bazi(_ chart: BaziChart) throws -> BaziEvidence.Result {
        try BaziEvidence.analyze(.init(pillars: chart.pillars, stemGods: chart.stemShiShen,
            hiddenStems: chart.hideGan, hiddenGods: chart.hideShiShen,
            elementPercents: chart.wuxingPercents)) { a, b in BaziTables.relationFull(a, b)?.0 }
    }

    static func ziwei(_ chart: ZiweiChart, focus: Int) throws -> ZiweiEvidence.Result {
        let palaces = chart.palaces.map { p in
            ZiweiEvidence.Palace(branch: p.branch, name: p.name, stem: p.stem,
                stars: (p.majors + p.minors).map { $0.star + ($0.mutagen.map { "化" + $0 } ?? "") },
                decadal: p.decadal)
        }
        return try ZiweiEvidence.analyze(palaces: palaces, focus: focus) { branch in
            ZiweiCore.flyFrom(chart, branch: branch).map { .init(kind: $0.kind, star: $0.star, target: $0.target) }
        }
    }

    static func qimen(_ chart: QimenEngine.Chart, receipt: String) -> QimenEvidence.Snapshot {
        let rows = chart.palaces.map { number, p in
            var flags = p.patterns.map { $0.name }
            if p.siHaiKong { flags.append("空亡") }
            if p.siHaiJiXing { flags.append("击刑") }
            if p.siHaiRuMu { flags.append("入墓") }
            if p.siHaiMenPo { flags.append("门迫") }
            return QimenEvidence.Palace(number: number, ground: p.diStem, heaven: p.tianStem,
                star: p.star, door: p.door, god: p.god, hostedStar: p.hostedStar,
                hostedStem: p.hostedTianStem, flags: flags)
        }
        return .init(receipt: receipt, ju: chart.ju, yang: chart.yang, chief: chart.zhiFuPalace,
                     envoy: chart.zhiShiPalace, palaces: rows)
    }

    static func heading(_ samples: [Double]) throws -> SiteEvidence.Heading {
        try SiteEvidence.heading(samples, circular: { samples in
            let value = CompassMath.circularMean(samples)
            return (value.mean, value.r)
        }, mountain: { CompassMath.mountain(for: $0) })
    }

    static func site(_ chart: FengshuiEngine.Chart, annualYear: Int) throws -> [SiteEvidence.Palace] {
        try SiteEvidence.rows(base: chart.base, mountain: chart.mtn, facing: chart.face,
            annual: FengshuiEngine.fly(center: FengshuiEngine.annualStar(year: annualYear), forward: true))
    }

    /// Caller supplies the frozen search context, not the current wall clock.
    static func dates(_ items: [ZejiView.ZejiItem], event: String, owner: UUID?, receipt: String,
                      start: Date, horizon: Int) -> DateEvidence.Snapshot {
        .init(event: event, owner: owner, receipt: receipt, start: start, horizon: horizon,
              candidates: items.map { .init(id: $0.id, date: $0.date, yi: $0.yiLine,
                                           ji: $0.jiLine, nativeSpecial: $0.isSpecial) })
    }
}
