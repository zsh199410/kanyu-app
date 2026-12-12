import Foundation

@main struct ThreeScopeAuditSmoke {
    static func main() {
        typealias A = ThreeTopicAnalysis
        typealias C = ThreeScopeAudit
        func f(_ id: String, _ title: String) -> A.Fact { .init(id: id, title: title, value: "fixture") }
        let b = A.Topic.career.baziIDs.map { f($0, $0) }
        let z = [f("ming","命宫"), f("shen","身宫"), f("ju","五行局"),
                 f("palace_0","官禄宫"), f("palace_1","命宫"), f("palace_2","迁移宫")]
        let c = [f("cross_bazi_0","事业·八字信号"),f("cross_ziwei_0","事业·紫微信号")]
        let q = ["pillars","ju","jieqi","zhifu","zhishi","palace_3"].map { f($0,$0) }
        let receipts = ["bazi":"本命收据","ziwei":"本命收据","cross":"双术收据","qimen":"事项收据"]
        func sections(_ cross: [A.Fact], _ ziwei: [A.Fact] = z) -> [A.Section] {
            A.organize(topic: .career, bazi: b, ziwei: ziwei, qimen: q, cross: cross, palace: 3, receipts: receipts)!
        }
        let good = sections(c)
        let rows = C.inspect(topic: .career, palace: 3, sections: good)
        precondition(rows.map(\.state) == [.present,.present,.present,.present,.separate])
        precondition(rows[2].evidenceIDs == ["cross_cross_bazi_0","cross_cross_ziwei_0"])
        precondition(C.inspect(topic: .career, palace: 3, sections: sections([c[0]]))[2].state == .partial)
        precondition(C.inspect(topic: .career, palace: 3, sections: sections([c[0],f("cross_ziwei_1","事业·紫微信号")]))[2].state == .partial)
        precondition(C.inspect(topic: .career, palace: 3, sections: sections([]))[2].state == .unavailable)
        precondition(C.inspect(topic: .career, palace: 3, sections: sections(c, Array(z.dropLast())))[1].state == .partial)
        precondition(C.inspect(topic: .career, palace: 4, sections: good)[3].state == .partial)
        precondition(C.inspect(topic: .career, palace: 10, sections: good).first?.state == .invalid)
        precondition(C.inspect(topic: .career, palace: 3, sections: good + [good[0]]).first?.state == .invalid)
        precondition(C.inspect(topic: .career, palace: 3, sections: Array(good.dropLast())).first?.state == .invalid)
        print("PASS 10 three-scope audit assertions; synthetic fixtures, no prediction validation")
    }
}
