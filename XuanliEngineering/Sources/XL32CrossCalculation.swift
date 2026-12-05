import Foundation

// Round32 B candidate: structured rule features only; no prediction sentences,
// health advice, financial advice, or unverified citations.
enum XL32CrossError: Error { case ownerMismatch, invalidInput, invalidChart }
struct XL32CrossReceipt: Equatable {
    let owner: UUID
    let pillars: [String]
    let counts: [String:Int]
    let flags: [String:Bool]
    let stars: [String:[String]]
    let branches: [String:String]
    let kinds: [String:String]
    let detailBranches: [String:String]
    let referenceYear: Int
    let annualHits: [String]
    let weakestElementIndex: Int
    let weakestElementPercent: Double
}
enum XL32CrossCalculation {
    static func calculate(profile: XLProfile, birth: XL22Birth, referenceYear:Int=Calendar.current.component(.year,from:Date())) throws -> XL32CrossReceipt {
        guard profile.id == birth.owner else { throw XL32CrossError.ownerMismatch }
        guard birth.valid,(1901...2098).contains(referenceYear) else { throw XL32CrossError.invalidInput }
        let bz = BaziEngine.paipan(clock:birth.clock,gender:birth.gender,longitude:birth.longitude)
        let zw = ZiweiEngine.chart(clock:birth.clock,gender:birth.gender,longitude:birth.longitude)
        return try features(owner:profile.id,bz:bz,zw:zw,referenceYear:referenceYear)
    }
    static func features(owner:UUID,bz:BaziChart,zw:ZiweiChart,referenceYear:Int=Calendar.current.component(.year,from:Date()))throws->XL32CrossReceipt {
        guard (1901...2098).contains(referenceYear),bz.pillars.count==4,bz.pillars.allSatisfy({ p in
            p.count==2 && p.first.map{BaziTables.wx[$0] != nil} == true &&
            p.last.map{BaziTables.cangGan[$0]?.isEmpty == false} == true
        }),let day=bz.rizhu.first,BaziTables.wx[day] != nil,
        bz.stemShiShen.count==4,bz.hideShiShen.count==4,
        bz.wuxingPercents.count==5,bz.wuxingPercents.allSatisfy({$0.isFinite && (0...100).contains($0)}),
        ["M","F"].contains(bz.gender),zw.palaces.count==12,zw.palaces.indices.contains(zw.mingGong),
        Set(zw.palaces.map(\.name)).count==12,
        let guanP=zw.palaces.first(where:{$0.name=="官禄"}),
        let caiP=zw.palaces.first(where:{$0.name=="财帛"}),
        let tianP=zw.palaces.first(where:{$0.name=="田宅"}),
        let fuP=zw.palaces.first(where:{$0.name=="夫妻"}),
        let jiP=zw.palaces.first(where:{$0.name=="疾厄"}),
        let monthBranch=bz.monthPillar.last,let monthStem=BaziTables.cangGan[monthBranch]?.first,
        let dayBranch=bz.dayPillar.last,
        let wx=BaziTables.wx[day]?.0,let dayWx=["木","火","土","金","水"].firstIndex(of:wx),
        let weakest=bz.wuxingPercents.indices.min(by:{bz.wuxingPercents[$0]<bz.wuxingPercents[$1]})
        else {throw XL32CrossError.invalidChart}
        func count(_ names:[String])->Int {
            bz.stemShiShen.filter{names.contains($0)}.count + bz.hideShiShen.flatMap{$0}.filter{names.contains($0)}.count
        }
        func root(_ names:[String])->Bool {
            bz.pillars.contains { p in
                guard let branch=p.last,let first=BaziTables.cangGan[branch]?.first else{return false}
                return names.contains(BaziTables.shiShen(day:day,stem:first))
            }
        }
        func hua(_ p:ZiweiPalace,_ kind:String)->[String] {
            (p.majors+p.minors).filter{$0.mutagen==kind}.map(\.star)
        }
        let guan=count(["正官","七杀"]),yin=count(["正印","偏印"]),shi=count(["食神","伤官"]),cai=count(["正财","偏财"])
        let caiRoot=root(["正财","偏财"])
        let guanStars=guanP.majors.map(\.star)
        let stable = !Set(guanStars).intersection(["紫微","天府","太阳","天机","天梁","太阴","文昌","文曲","左辅","右弼"]).isEmpty
        let pioneer = !Set(guanStars).intersection(["破军","七杀","贪狼","武曲","廉贞"]).isEmpty
        let strong=guan>=3 || (guan>=1 && yin>=2),food=shi>=3 && cai>=1
        let monthSS=BaziTables.shiShen(day:day,stem:monthStem)
        let jianLu=monthSS=="比肩" || monthSS=="劫财"
        let quan=hua(guanP,"权"),guanLu=hua(guanP,"禄")
        let careerBranch:String
        if strong && stable {careerBranch="career.1"}
        else if food && pioneer {careerBranch="career.2"}
        else if jianLu && (pioneer || !quan.isEmpty || !guanLu.isEmpty) {careerBranch="career.3"}
        else {careerBranch="career.4"}
        let career=careerBranch != "career.4"
        let geName=monthSS=="比肩" ? "建禄格" : (BaziTables.wx[day]?.1==1 ? "阳刃格":"月劫格")
        let direction=strong ? "strong":(food ? "food":(jianLu ? "jianLu":"none"))
        let rhythm=stable ? "stable":(pioneer ? "pioneer":"none")
        let ku=BaziTables.caiKuBranch(dayWx:dayWx),kuN=bz.pillars.filter{$0.last==ku}.count
        let luCai=hua(caiP,"禄"),luTian=hua(tianP,"禄"),jiCai=hua(caiP,"忌")
        let luHit = !luCai.isEmpty || !luTian.isEmpty
        let good = !Set(caiP.majors.map(\.star)).intersection(["武曲","太阴","天府","紫微"]).isEmpty
        let wealthKind:String,wealthBranch:String
        if cai>=2 && caiRoot && (luHit || good) {wealthKind="tongPin";wealthBranch="wealth.1"}
        else if cai<=1 && !caiRoot && !jiCai.isEmpty {wealthKind="tongPin";wealthBranch="wealth.2"}
        else if caiRoot && !jiCai.isEmpty {wealthKind="fenQi";wealthBranch="wealth.3"}
        else {wealthKind="huBu";wealthBranch="wealth.4"}
        let mode=(guan>=2 && cai>=1 && caiRoot) ? "工资型":((shi>=2 && cai>=2) ? "经营型":"守成型")
        // YearlyModule.report L28 returns BaziChart.yearGanZhi exactly; no report prose is consumed.
        var annualHits:[String]=[]
        for year in referenceYear...(referenceYear+11) {
            let gz=BaziChart.yearGanZhi(year)
            guard let stem=gz.first,let branch=gz.last else{throw XL32CrossError.invalidChart}
            var reasons:[String]=[]
            if BaziTables.relationFull(branch,ku)?.0=="冲"{reasons.append("storeClash")}
            if BaziTables.relationFull(branch,dayBranch)?.0=="冲"{reasons.append("dayClash")}
            let ss=BaziTables.shiShen(day:day,stem:stem)
            if ss=="比肩" || ss=="劫财"{reasons.append("peerStem")}
            if !reasons.isEmpty{annualHits.append("\(year)|\(gz)|"+reasons.joined(separator:","))}
            if annualHits.count>=2{break}
        }
        let names=bz.gender=="M" ? ["正财","偏财"]:["正官","七杀"]
        let spouse=count(names),spouseRoot=root(names),jiFu=hua(fuP,"忌")
        let hong=fuP.minors.contains{$0.star=="红鸾" || $0.star=="天喜"}
        let shenSha=Set(BaziTables.shenSha(bz).flatMap{$0})
        var bestWeight=0,relation="",relationPillar=""
        for (i,p) in bz.pillars.enumerated() where i != 2 {
            if let branch=p.last,let r=BaziTables.relationFull(branch,dayBranch),r.1>bestWeight {
                bestWeight=r.1;relation=r.0;relationPillar=String(i)
            }
        }
        let loveKind:String,loveBranch:String
        if spouse>=1 && spouseRoot && jiFu.isEmpty{loveKind="tongPin";loveBranch="love.1"}
        else if spouse==0 && !jiFu.isEmpty{loveKind="tongPin";loveBranch="love.2"}
        else if spouse>=1 && spouseRoot && !jiFu.isEmpty{loveKind="fenQi";loveBranch="love.3"}
        else {loveKind="huBu";loveBranch="love.4"}
        let weak=bz.wuxingPercents[weakest]<15
        let sha=(jiP.majors+jiP.minors).map(\.star).filter{["擎羊","陀罗","火星","铃星","地空","地劫"].contains($0)}
        return XL32CrossReceipt(owner:owner,pillars:bz.pillars,
            counts:["guan":guan,"yin":yin,"shi":shi,"cai":cai,"ku":kuN,"spouse":spouse,"relationWeight":bestWeight,"dayWx":dayWx,"weakestRounded":Int(bz.wuxingPercents[weakest].rounded())],
            flags:["caiRoot":caiRoot,"stable":stable,"pioneer":pioneer,"strong":strong,"food":food,"jianLu":jianLu,"luHit":luHit,"good":good,"spouseRoot":spouseRoot,"hong":hong,"guChen":shenSha.contains("孤辰"),"guaSu":shenSha.contains("寡宿"),"weak":weak],
            stars:["guan":guanStars,"ming":zw.palaces[zw.mingGong].majors.map(\.star),"quan":quan,"guanLu":guanLu,"cai":caiP.majors.map(\.star),"luCai":luCai,"luTian":luTian,"jiCai":jiCai,"fu":fuP.majors.map(\.star),"jiFu":jiFu,"ji":jiP.majors.map(\.star),"sha":sha],
            branches:["ku":String(ku),"monthSS":monthSS,"day":String(dayBranch),"relation":relation,"relationPillar":relationPillar,"monthStem":String(monthStem),"weakestWx":["木","火","土","金","水"][weakest],"relationBranch":relationPillar.isEmpty ? "":String(bz.pillars[Int(relationPillar)!].last!)],
            kinds:["career":career ? "tongPin":"huBu","wealth":wealthKind,"love":loveKind,"health":weak == !sha.isEmpty ? "tongPin":"huBu"],
            detailBranches:["career":careerBranch,"wealth":wealthBranch,"love":loveBranch,"health":weak == !sha.isEmpty ? (weak ? "health.1":"health.2"):"health.3","geName":geName,"direction":direction,"rhythm":rhythm,"mode":mode],
            referenceYear:referenceYear,annualHits:annualHits,
            weakestElementIndex:weakest,weakestElementPercent:bz.wuxingPercents[weakest])
    }
}
