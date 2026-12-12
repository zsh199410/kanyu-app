import Foundation

@main struct ThreeTopicSmoke {
    static func main() {
        typealias A = ThreeTopicAnalysis
        func f(_ id: String, _ title: String, _ value: String = "测试") -> A.Fact { .init(id: id, title: title, value: value) }
        let b = [f("pillars", "四柱"), f("day_master", "日主"), f("ten_gods", "十神"), f("decades", "大运")]
        let z = [f("ming", "命宫"), f("palace_2", "官禄宫"), f("palace_3", "财帛宫"), f("palace_4", "夫妻宫")]
        let q = [f("pillars", "事项四柱"), f("ju", "局数"), f("palace_1", "1宫"), f("palace_9", "9宫")]
        let c = [f("cross_bazi_0", "事业·八字信号"), f("cross_ziwei_0", "事业·紫微信号"), f("cross_bazi_1", "财运·八字信号"), f("cross_bazi_3", "健康·八字信号")]
        func run(_ t: A.Topic, _ palace: Int? = nil) -> [A.Section] { A.organize(topic: t, bazi: b, ziwei: z, qimen: q, cross: c, palace: palace, receipts: ["qimen":"事项收据"])! }
        let career = run(.career, 9)
        precondition(career.map(\.id) == ["bazi", "ziwei", "cross", "qimen"])
        precondition(career[1].facts.contains(z[1]) && !career[1].facts.contains(z[2]))
        precondition(career[2].facts == Array(c.prefix(2)))
        precondition(career[3].facts.contains(q[3]) && !career[3].facts.contains(q[2]))
        precondition(career[3].receipt == "事项收据")
        precondition(run(.wealth)[1].facts.contains(z[2]))
        precondition(run(.relationships)[1].facts.contains(z[3]))
        precondition(run(.overview)[2].facts.isEmpty)
        precondition(run(.timing)[0].facts.contains(b[3]))
        precondition(!run(.overview)[3].facts.contains(q[2]))
        precondition(A.organize(topic: .career, bazi: b + [b[0]], ziwei: z, qimen: q, cross: c, palace: nil, receipts: [:]) == nil)
        precondition(A.organize(topic: .career, bazi: b, ziwei: z, qimen: q, cross: c, palace: 10, receipts: [:]) == nil)
        let balanced = A.balanced(career, limit: 4)
        precondition(balanced.map(\.id) == ["bazi_day_master", "ziwei_ming", "cross_cross_bazi_0", "qimen_pillars"])
        precondition(A.balanced(career, limit: 0).isEmpty)
        precondition(A.balanced(career + [career[0]]).isEmpty)
        precondition(Set(A.balanced(career).map(\.id)).count == A.balanced(career).count)
        print("PASS: 16 independent topic evidence assertions")
    }
}
