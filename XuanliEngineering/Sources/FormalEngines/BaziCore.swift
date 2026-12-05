// 八字模块（综合 App 第一块新拼图，并入堪舆仓库 2026-10-30）
// 引擎：lunar-swift（6tail，与服务端 lunar-python 同谱系，MIT）＋自研真太阳时层。
// 口径钉死（八字线定版）：晚子时 sect=2 显式设置；月干/时干五虎遁/五鼠遁复算互校；
// 胎元/胎息/命宫/身宫随盘输出（对标问真三层盘面，金标准盘 12 例对拍守口径）。
// 细盘层（藏干/十神/长生/纳音/旬空）为查表自算移植，2026-10-30 已与 paipan.py 库输出
// 在 12 例金标准盘上逐项对拍全过（原型验证记录见 sanhe-app），不猜 lunar-swift 未核对的接口。
import SwiftUI
import LunarSwift
import UIKit

struct BaziChart {
    var yearPillar: String; var monthPillar: String; var dayPillar: String; var timePillar: String
    var rizhu: String
    var taiYuan: String; var taiXi: String; var mingGong: String; var shenGong: String
    var qiyunDirection: String; var qiyunDate: String
    var dayunGanZhi: [String]
    // 专业细盘（v2 双层密度下层）
    var stemShiShen: [String]      // 年/月/日/时 四干十神（日干位为「日主」）
    var hideGan: [[String]]        // 四支藏干（本气在前）
    var hideShiShen: [[String]]    // 藏干对应十神
    var diShi: [String]            // 长生十二宫：日干在四支的地势
    var naYin: [String]            // 四柱纳音
    var xunKong: String            // 日柱旬空
    var wuxingPercents: [Double]   // 五行占比（木火土金水）：天干各 1，藏干本气 1/中气 0.5/余气 0.3，归一化
    var birthYear: Int = 0
    var gender: String = "M"
    var siliText: String = ""
    // 预测单收据字段（排盘时一次算好，海报与速览卡直接取用）
    var birthDate: Date = Date()       // 出生钟表时间（输入原值）
    var trueSolarDate: Date? = nil     // 真太阳时校正后时间（未给经度时为 nil）
    var longitude: Double? = nil       // 排盘所用经度（未给时为 nil）
    var lunarText: String = ""         // 农历：甲辰年冬月廿一
    var prevJieQiText: String = ""     // 上一节：大雪 12-06 23:17
    var nextJieQiText: String = ""     // 下一节：冬至 12-21 17:20
    var nextJieQiGapText: String = ""  // 出生距下一节：距下一节冬至约 3 小时（48 小时内写小时，否则写天数）
    var pillars: [String] { [yearPillar, monthPillar, dayPillar, timePillar] }
    var qiyunYear: Int { Int(qiyunDate.prefix(4)) ?? 0 }
    func dayunStartYear(_ i: Int) -> Int { qiyunYear + i * 10 }
    static func yearGanZhi(_ year: Int) -> String {
        let tg = Array("甲乙丙丁戊己庚辛壬癸"); let dz = Array("子丑寅卯辰巳午未申酉戌亥")
        let y60 = ((year - 4) % 60 + 60) % 60
        return String(tg[y60 % 10]) + String(dz[y60 % 12])
    }
}

// MARK: - 细盘查表层（与 paipan.py 同口径，原型对拍 12/12）
enum BaziTables {
    static let TG = Array("甲乙丙丁戊己庚辛壬癸")
    static let DZ = Array("子丑寅卯辰巳午未申酉戌亥")
    static let cangGan: [Character: [Character]] = [
        "子": ["癸"], "丑": ["己", "癸", "辛"], "寅": ["甲", "丙", "戊"], "卯": ["乙"],
        "辰": ["戊", "乙", "癸"], "巳": ["丙", "庚", "戊"], "午": ["丁", "己"],
        "未": ["己", "丁", "乙"], "申": ["庚", "壬", "戊"], "酉": ["辛"],
        "戌": ["戊", "辛", "丁"], "亥": ["壬", "甲"]]
    // 天干 → (五行, 阳=1/阴=0)
    static let wx: [Character: (String, Int)] = [
        "甲": ("木", 1), "乙": ("木", 0), "丙": ("火", 1), "丁": ("火", 0), "戊": ("土", 1),
        "己": ("土", 0), "庚": ("金", 1), "辛": ("金", 0), "壬": ("水", 1), "癸": ("水", 0)]
    static let sheng: [String: String] = ["木": "火", "火": "土", "土": "金", "金": "水", "水": "木"]
    static let ke: [String: String] = ["木": "土", "土": "水", "水": "火", "火": "金", "金": "木"]
    static func shiShen(day: Character, stem: Character) -> String {
        let (dw, dy) = wx[day]!; let (sw, sy) = wx[stem]!; let same = dy == sy
        if sw == dw { return same ? "比肩" : "劫财" }
        if sheng[dw] == sw { return same ? "食神" : "伤官" }
        if ke[dw] == sw { return same ? "偏财" : "正财" }
        if ke[sw] == dw { return same ? "七杀" : "正官" }
        return same ? "偏印" : "正印"
    }
    static let changShengStart: [Character: Character] = [
        "甲": "亥", "乙": "午", "丙": "寅", "丁": "酉", "戊": "寅",
        "己": "酉", "庚": "巳", "辛": "子", "壬": "申", "癸": "卯"]
    static let states = ["长生", "沐浴", "冠带", "临官", "帝旺", "衰", "病", "死", "墓", "绝", "胎", "养"]
    static func diShi(day: Character, branch: Character) -> String {
        let start = DZ.firstIndex(of: changShengStart[day]!)!
        var off = (DZ.firstIndex(of: branch)! - start + 12) % 12
        if wx[day]!.1 == 0 { off = (12 - off) % 12 }  // 阴干逆行
        return states[off]
    }
    // 神煞（通行表）：按日干/年支/日支/月支查到每柱地支上，返回柱序→神煞名
    static func shenSha(_ c: BaziChart) -> [[String]] {
        let stems = [c.yearPillar, c.monthPillar, c.dayPillar, c.timePillar].map { String($0.prefix(1)) }
        let brs = [c.yearPillar, c.monthPillar, c.dayPillar, c.timePillar].map { String($0.suffix(1)) }
        let ds = c.rizhu, yb = brs[0], db = brs[2], mb = brs[1]
        var out: [[String]] = [[], [], [], []]
        func add(_ name: String, _ branch: String) { for i in 0..<4 where brs[i] == branch { out[i].append(name) } }
        let tianyi: [String: [String]] = ["甲": ["丑", "未"], "戊": ["丑", "未"], "乙": ["子", "申"], "己": ["子", "申"], "丙": ["亥", "酉"], "丁": ["亥", "酉"], "壬": ["卯", "巳"], "癸": ["卯", "巳"], "庚": ["寅", "午"], "辛": ["寅", "午"]]
        tianyi[ds]?.forEach { add("天乙贵人", $0) }
        // 太极贵人（日干查地支）：甲乙子午、丙丁卯酉、戊己辰戌丑未、庚辛寅亥、壬癸巳申
        let taiji: [String: [String]] = ["甲": ["子", "午"], "乙": ["子", "午"], "丙": ["卯", "酉"], "丁": ["卯", "酉"], "戊": ["辰", "戌", "丑", "未"], "己": ["辰", "戌", "丑", "未"], "庚": ["寅", "亥"], "辛": ["寅", "亥"], "壬": ["巳", "申"], "癸": ["巳", "申"]]
        taiji[ds]?.forEach { add("太极贵人", $0) }
        let stemBranch: [(String, [String: String])] = [
            ("文昌", ["甲": "巳", "乙": "午", "丙": "申", "丁": "酉", "戊": "申", "己": "酉", "庚": "亥", "辛": "子", "壬": "寅", "癸": "卯"]),
            ("学堂", ["甲": "亥", "乙": "午", "丙": "寅", "丁": "酉", "戊": "寅", "己": "酉", "庚": "巳", "辛": "子", "壬": "申", "癸": "卯"]),
            ("禄神", ["甲": "寅", "乙": "卯", "丙": "巳", "戊": "巳", "丁": "午", "己": "午", "庚": "申", "辛": "酉", "壬": "亥", "癸": "子"]),
            ("羊刃", ["甲": "卯", "乙": "辰", "丙": "午", "丁": "未", "戊": "午", "己": "未", "庚": "酉", "辛": "戌", "壬": "子", "癸": "丑"]),
            ("金舆", ["甲": "辰", "乙": "巳", "丙": "未", "丁": "申", "戊": "未", "己": "申", "庚": "戌", "辛": "亥", "壬": "丑", "癸": "寅"]),
        ]
        for (name, tab) in stemBranch { if let b = tab[ds] { add(name, b) } }
        // 三合组类（桃花/驿马/华盖/将星/劫煞/亡神）：年支、日支各查一次，去重
        let triads: [[String]: (tao: String, ma: String, hua: String, jiang: String, jie: String, wang: String)] = [
            ["申", "子", "辰"]: ("酉", "寅", "辰", "子", "巳", "亥"),
            ["寅", "午", "戌"]: ("卯", "申", "戌", "午", "亥", "巳"),
            ["巳", "酉", "丑"]: ("午", "亥", "丑", "酉", "寅", "申"),
            ["亥", "卯", "未"]: ("子", "巳", "未", "卯", "申", "寅"),
        ]
        var seen = Set<String>()
        for base in [yb, db] {
            for (members, v) in triads where members.contains(base) {
                for (n, b) in [("桃花", v.tao), ("驿马", v.ma), ("华盖", v.hua), ("将星", v.jiang), ("劫煞", v.jie), ("亡神", v.wang)] {
                    if seen.insert(n + b).inserted { add(n, b) }
                }
            }
        }
        // 红鸾/天喜（年支查）
        let hong: [String: String] = ["子": "卯", "丑": "寅", "寅": "丑", "卯": "子", "辰": "亥", "巳": "戌", "午": "酉", "未": "申", "申": "未", "酉": "午", "戌": "巳", "亥": "辰"]
        if let h = hong[yb], let hi = DZ.firstIndex(of: Character(h)) { add("红鸾", h); add("天喜", String(DZ[(hi + 6) % 12])) }
        // 孤辰/寡宿（年支组）
        let gu: [[String]: (String, String)] = [["亥", "子", "丑"]: ("寅", "戌"), ["寅", "卯", "辰"]: ("巳", "丑"), ["巳", "午", "未"]: ("申", "辰"), ["申", "酉", "戌"]: ("亥", "未")]
        for (members, v) in gu where members.contains(yb) { add("孤辰", v.0); add("寡宿", v.1) }
        // 月德（月支三合→天干，落在柱干）
        let yuede: [String: String] = ["寅": "丙", "午": "丙", "戌": "丙", "申": "壬", "子": "壬", "辰": "壬", "亥": "甲", "卯": "甲", "未": "甲", "巳": "庚", "酉": "庚", "丑": "庚"]
        if let g = yuede[mb] { for i in 0..<4 where stems[i] == g { out[i].append("月德贵人") } }
        // 天德（月支查：干/支混合表）
        // 2026-11-08 天德订正（《三命通会》卷三〈论天月德〉：十一月巳、十二月庚）：
        // 子月值巳为地支、丑月值庚为天干，旧表两值错放于对方的干／支表导致互换。
        let tiandeStem: [String: String] = ["寅": "丁", "辰": "壬", "巳": "辛", "未": "甲", "申": "癸", "戌": "丙", "亥": "乙", "丑": "庚"]
        let tiandeBranch: [String: String] = ["卯": "申", "午": "亥", "酉": "寅", "子": "巳"]
        if let g = tiandeStem[mb] { for i in 0..<4 where stems[i] == g { out[i].append("天德贵人") } }
        if let b = tiandeBranch[mb] { add("天德贵人", b) }
        return out
    }

    static let naYinTable = ["海中金", "炉中火", "大林木", "路旁土", "剑锋金", "山头火", "涧下水", "城头土",
        "白蜡金", "杨柳木", "泉中水", "屋上土", "霹雳火", "松柏木", "长流水", "沙中金", "山下火", "平地木",
        "壁上土", "金箔金", "覆灯火", "天河水", "大驿土", "钗钏金", "桑柘木", "大溪水", "沙中土", "天上火",
        "石榴木", "大海水"]
    static func gzIndex(_ gz: String) -> Int {
        let s = TG.firstIndex(of: gz.first!)!; let b = DZ.firstIndex(of: gz.last!)!
        for i in 0..<60 where i % 10 == s && i % 12 == b { return i }
        return 0
    }
    static func naYin(_ gz: String) -> String { naYinTable[gzIndex(gz) / 2] }
    static func xunKong(dayPillar: String) -> String {
        let i = gzIndex(dayPillar); let head = i - i % 10; let hb = head % 12
        var covered = Set<Int>(); for k in 0..<10 { covered.insert((hb + k) % 12) }
        return DZ.enumerated().filter { !covered.contains($0.offset) }.map { String($0.element) }.joined()
    }

    // MARK: - 预测单长图共用测算（海报与速览卡同口径，全部逐人现算，不写死）
    /// 财库支（日主五行定：《三命通会》墓库说，木未、火戌、土辰、水辰、金丑）
    static func caiKuBranch(dayWx: Int) -> Character { ["未", "戌", "辰", "丑", "辰"][dayWx] }
    /// 真假财库：库支见几处、逢冲、落空亡——三条实算拼成一句，不另编
    static func caiKuReport(chart: BaziChart) -> String {
        let dayWx = ["木", "火", "土", "金", "水"].firstIndex(of: wx[chart.rizhu.first!]?.0 ?? "") ?? 2
        let ku = caiKuBranch(dayWx: dayWx)
        let hits = chart.pillars.filter { $0.last! == ku }
        if hits.isEmpty { return "原局不见财库\(ku)支，钱来钱去偏活，聚散靠规则外置（单独账户、固定转存）。" }
        let chonged = chart.pillars.contains { p in p.last! != ku && relationFull(p.last!, ku)?.0 == "冲" }
        let konged = chart.xunKong.contains(ku)
        var verdict = "原局见真财库「\(ku)」\(hits.count)处"
        if chonged && konged { verdict += "，但库逢冲又落空亡——财进出都猛、留存偏虚，须靠制度锁财" }
        else if chonged { verdict += "，库逢冲——逢冲库之年财动大、进出都猛" }
        else if konged { verdict += "，库落空亡（旬空\(chart.xunKong)）——聚财须防虚，见财先落袋" }
        else { verdict += "——财有入库之象，攒钱靠制度（自动储蓄、不动产、定期）" }
        return verdict + "。"
    }
    /// 财气通门户检验（《滴天髓》何知章口径，与解盘引擎财运形态同判）：财星透干／有根／通月令日支门户
    static func caiQiMenHu(chart: BaziChart) -> String {
        let day = chart.rizhu.first!
        let allSS = chart.stemShiShen + chart.hideShiShen.flatMap { $0 }
        let shi = allSS.filter { $0 == "食神" || $0 == "伤官" }.count
        let cai = allSS.filter { $0 == "正财" || $0 == "偏财" }.count
        let caiWx = Set(Array("甲乙丙丁戊己庚辛壬癸").filter { shiShen(day: day, stem: $0) == "正财" || shiShen(day: day, stem: $0) == "偏财" }.compactMap { wx[$0]?.0 })
        let tou = chart.pillars.contains { p in caiWx.contains(wx[p.first!]?.0 ?? "") }
        let gen = chart.pillars.contains { p in (cangGan[p.last!] ?? []).contains { caiWx.contains(wx[$0]?.0 ?? "") } }
        let menhu = [chart.monthPillar.last!, chart.dayPillar.last!].contains { b in (cangGan[b] ?? []).contains { caiWx.contains(wx[$0]?.0 ?? "") } }
        let facts = "财星\(tou ? "透干" : "藏而不透")、\(gen ? "有根" : "无根")、\(menhu ? "通月令／日支门户" : "未通门户")"
        if shi > 0 && cai > 0 && gen { return facts + "——财气通门户：食伤生财链连通、财有根，量级往上看一档。" }
        if shi > 0 && (cai == 0 || !gen) { return facts + "——食伤有气但财路未通（财不见或无根），量级按现有档看，不宜高估。" }
        return facts + "——食伤未现，财气通门户一查未通，量级按现有档看。"
    }
    /// 主导十神：四干（除日主）＋全部藏干十神计频最高者；并列时按十神固定序取首位（确定性，不随字典序漂移）
    static func dominantShiShen(chart: BaziChart) -> String {
        var cnt: [String: Int] = [:]
        for (i, s) in chart.stemShiShen.enumerated() where i != 2 { cnt[s, default: 0] += 1 }
        for arr in chart.hideShiShen { for s in arr { cnt[s, default: 0] += 1 } }
        let order = ["比肩", "劫财", "食神", "伤官", "偏财", "正财", "七杀", "正官", "偏印", "正印"]
        return order.max(by: { (cnt[$0] ?? 0) < (cnt[$1] ?? 0) }) ?? "—"
    }
    /// 配偶星与配偶宫：男财女官是否入局；配偶宫＝日支本气十神
    static func peiOuXing(chart: BaziChart) -> (names: [String], present: Bool, palace: String) {
        let names = chart.gender == "M" ? ["正财", "偏财"] : ["正官", "七杀"]
        let all = chart.stemShiShen + chart.hideShiShen.flatMap { $0 }
        let present = names.contains { all.contains($0) }
        let palace = chart.hideShiShen[2].first ?? "—"
        return (names, present, palace)
    }
    static func relationFull(_ a: Character, _ b: Character) -> (String, Int)? {
        if a == b {
            return ["辰", "午", "酉", "亥"].contains(a) ? ("刑", 4) : ("伏吟", 1)
        }
        let chong: [Character: Character] = ["子":"午","午":"子","丑":"未","未":"丑","寅":"申","申":"寅","卯":"酉","酉":"卯","辰":"戌","戌":"辰","巳":"亥","亥":"巳"]
        if chong[a] == b { return ("冲", 5) }
        let xingTriples: [Set<Character>] = [["寅","巳","申"], ["丑","戌","未"]]
        if xingTriples.contains(where: { $0.contains(a) && $0.contains(b) }) || (["子","卯"].contains(a) && ["子","卯"].contains(b)) {
            return ("刑", 4)
        }
        let chuan: [Character: Character] = ["子":"未","未":"子","丑":"午","午":"丑","寅":"巳","巳":"寅","卯":"辰","辰":"卯","申":"亥","亥":"申","酉":"戌","戌":"酉"]
        if chuan[a] == b { return ("穿", 3) }
        if relation(a, b) == "合" { return ("合", 2) }
        let po: [Character: Character] = ["子":"酉","酉":"子","卯":"午","午":"卯","辰":"丑","丑":"辰","戌":"未","未":"戌","寅":"亥","亥":"寅","巳":"申","申":"巳"]
        if po[a] == b { return ("破", 1) }
        return nil
    }
    static func relation(_ a: Character, _ b: Character) -> String? {
        let chong: [Character: Character] = ["子":"午","午":"子","丑":"未","未":"丑","寅":"申","申":"寅","卯":"酉","酉":"卯","辰":"戌","戌":"辰","巳":"亥","亥":"巳"]
        let he: [Character: Character] = ["子":"丑","丑":"子","寅":"亥","亥":"寅","卯":"戌","戌":"卯","辰":"酉","酉":"辰","巳":"申","申":"巳","午":"未","未":"午"]
        if chong[a] == b { return "冲" }
        if he[a] == b { return "合" }
        return nil
    }

    // MARK: - 原局刑冲合会动态高亮（build-95）
    // 规则源：knowledge/刑冲合会害破.md——天干五合化气、六合化气、三合（中神铁则）、六冲要旨、六害（穿）、三刑。
    // 只算指令列的六种：天干五合、地支六合、三合局、六冲、相刑、穿害（六破与伏吟不入高亮）。
    struct PillarRelation: Hashable {
        let kind: String      // 五合 / 六合 / 三合 / 六冲 / 相刑 / 穿害
        let pillars: [Int]    // 原局中被牵动的柱下标（0 年 1 月 2 日 3 时）
        let text: String      // 白话提示句
    }
    static let wuHeMap: [Character: (Character, String)] = [
        "甲": ("己", "土"), "己": ("甲", "土"),
        "乙": ("庚", "金"), "庚": ("乙", "金"),
        "丙": ("辛", "水"), "辛": ("丙", "水"),
        "丁": ("壬", "木"), "壬": ("丁", "木"),
        "戊": ("癸", "火"), "癸": ("戊", "火")
    ]
    // 三合按生—旺—墓顺序列（与知识库一致）；center 为中神，缺中神不成局
    static let sanHeGroups: [(display: String, members: Set<Character>, center: Character, wx: String)] = [
        ("申子辰", ["申", "子", "辰"], "子", "水"),
        ("亥卯未", ["亥", "卯", "未"], "卯", "木"),
        ("寅午戌", ["寅", "午", "戌"], "午", "火"),
        ("巳酉丑", ["巳", "酉", "丑"], "酉", "金")
    ]
    // 六合化气（午未合土从通说，另有合火一说见知识库）
    static let liuHeWx: [Character: String] = [
        "子": "土", "丑": "土", "寅": "木", "亥": "木", "卯": "火", "戌": "火",
        "辰": "金", "酉": "金", "巳": "水", "申": "水", "午": "土", "未": "土"
    ]
    // 六冲白话要旨（知识库原文缩写）
    static let chongNote: [String: String] = [
        "子午": "谋动变迁，日常秩序易动", "丑未": "谋事不遂，宜缓不宜急",
        "寅申": "道路相冲，人事易动", "卯酉": "门户分异，失脱更改",
        "辰戌": "悲喜交集，进出都猛", "巳亥": "事多反复，重求轻得"
    ]
    static let palaceNames = ["年柱", "提纲", "夫妻宫", "子女宫"]
    static func wxIdxOfName(_ n: String) -> Int { ["木", "火", "土", "金", "水"].firstIndex(of: n) ?? 0 }
    // 五行相对日主的十神类别：0 比劫 1 食伤 2 财 3 官 4 印
    static func wxRoleName(dayWx: Int, keyWx: Int) -> String {
        ["比劫", "食伤", "财", "官", "印"][(keyWx - dayWx + 5) % 5]
    }
    /// 点一柱（或下钻某步大运／某年流年）时，算出与之发生五合／六合／三合／冲／刑／穿的原局柱。
    /// sourcePillar 为点柱下标；下钻大运流年时为 nil（源不在原局内，sourceLabel 为 "丁丑运" / "2026 丙午年"）。
    static func pillarRelations(pillars: [String], dayWx: Int, sourcePillar: Int?, sourceStem: Character, sourceBranch: Character, sourceLabel: String) -> [PillarRelation] {
        var out: [PillarRelation] = []
        let cols = ["年柱", "月柱", "日柱", "时柱"]
        let srcName = sourceLabel.isEmpty ? cols[sourcePillar ?? 0] : sourceLabel
        // 天干五合
        if let (partner, huaWx) = wuHeMap[sourceStem] {
            for (i, p) in pillars.enumerated() where i != sourcePillar && p.first! == partner {
                let role = wxRoleName(dayWx: dayWx, keyWx: wxIdxOfName(huaWx))
                out.append(PillarRelation(kind: "五合", pillars: [i], text: "\(srcName)\(sourceStem)与\(cols[i])\(partner)五合化\(huaWx)，合入\(role)"))
            }
        }
        // 地支六合／六冲／相刑／穿害（逐柱对）
        for (i, p) in pillars.enumerated() where i != sourcePillar {
            let b = p.last!
            if let r = relationFull(sourceBranch, b) {
                switch r.0 {
                case "合":
                    let huaWx = liuHeWx[sourceBranch] ?? ""
                    let role = wxRoleName(dayWx: dayWx, keyWx: wxIdxOfName(huaWx))
                    out.append(PillarRelation(kind: "六合", pillars: [i], text: "\(srcName)\(sourceBranch)与\(cols[i])\(b)六合化\(huaWx)，合入\(role)"))
                case "冲":
                    let note = chongNote["\(sourceBranch)\(b)"] ?? chongNote["\(b)\(sourceBranch)"] ?? "谋动变迁"
                    out.append(PillarRelation(kind: "六冲", pillars: [i], text: "\(srcName)\(sourceBranch)冲\(cols[i])\(b)，\(palaceNames[i])受冲：\(note)"))
                case "刑":
                    out.append(PillarRelation(kind: "相刑", pillars: [i], text: "\(srcName)\(sourceBranch)刑\(cols[i])\(b)，\(palaceNames[i])有刑：上下不相合，宜缓不宜急"))
                case "穿":
                    out.append(PillarRelation(kind: "穿害", pillars: [i], text: "\(srcName)\(sourceBranch)穿\(cols[i])\(b)，\(palaceNames[i])有穿：事多阻抑，宜守不宜进"))
                default:
                    break
                }
            }
        }
        // 地支三合局（源支＋其余柱支凑齐三支、且中神在列才成局；下钻时源支可补第三支）
        var present = Set<Character>([sourceBranch])
        for (i, p) in pillars.enumerated() where i != sourcePillar { present.insert(p.last!) }
        for g in sanHeGroups where g.members.contains(sourceBranch) {
            if g.members.isSubset(of: present), present.contains(g.center) {
                var idxs: [Int] = []
                if let sp = sourcePillar { idxs.append(sp) }
                for (i, p) in pillars.enumerated() where i != sourcePillar && g.members.contains(p.last!) { idxs.append(i) }
                let role = wxRoleName(dayWx: dayWx, keyWx: wxIdxOfName(g.wx))
                let text = sourceLabel.isEmpty
                    ? "\(g.display)三合\(g.wx)局，引动\(role)"
                    : "\(srcName)与原局成\(g.display)三合\(g.wx)局，引动\(role)"
                out.append(PillarRelation(kind: "三合", pillars: idxs, text: text))
            }
        }
        return out
    }
    static func monthGanZhi(yearStem: Character, monthBranch: Character) -> String {
        let startMap: [Character: Int] = ["甲":2,"己":2,"乙":4,"庚":4,"丙":6,"辛":6,"丁":8,"壬":8,"戊":0,"癸":0]
        let off = (DZ.firstIndex(of: monthBranch)! - DZ.firstIndex(of: "寅")! + 12) % 12
        return String(TG[(startMap[yearStem]! + off) % 10]) + String(monthBranch)
    }
    static func timeGanZhi(dayStem: Character, hour: Int) -> String {
        let startMap: [Character: Int] = ["甲":0,"己":0,"乙":2,"庚":2,"丙":4,"辛":4,"丁":6,"壬":6,"戊":8,"癸":8]
        let branch = DZ[((hour + 1) / 2) % 12]
        return String(TG[(startMap[dayStem]! + DZ.firstIndex(of: branch)!) % 10]) + String(branch)
    }
    static func wuxingPercents(pillars: [String]) -> [Double] {
        let order = ["木", "火", "土", "金", "水"]
        var score: [String: Double] = [:]
        let weights = [1.0, 0.5, 0.3]
        for p in pillars {
            score[wx[p.first!]!.0, default: 0] += 1.0
            for (i, h) in cangGan[p.last!]!.enumerated() {
                score[wx[h]!.0, default: 0] += weights[min(i, 2)]
            }
        }
        let total = order.reduce(0) { $0 + (score[$1] ?? 0) }
        return order.map { (score[$0] ?? 0) / total * 100 }
    }
}

enum BaziEngine {
    private static let TG = Array("甲乙丙丁戊己庚辛壬癸")
    private static let DZ = Array("子丑寅卯辰巳午未申酉戌亥")
    private static func wuhu(yearStem: Character, monthBranch: Character) -> Character {
        let startMap: [Character: Int] = ["甲":2,"己":2,"乙":4,"庚":4,"丙":6,"辛":6,"丁":8,"壬":8,"戊":0,"癸":0]
        let off = (DZ.firstIndex(of: monthBranch)! - DZ.firstIndex(of: "寅")! + 12) % 12
        return TG[(startMap[yearStem]! + off) % 10]
    }
    private static func wushu(dayStem: Character, hourBranch: Character) -> Character {
        let startMap: [Character: Int] = ["甲":0,"己":0,"乙":2,"庚":2,"丙":4,"辛":4,"丁":6,"壬":6,"戊":8,"癸":8]
        return TG[(startMap[dayStem]! + DZ.firstIndex(of: hourBranch)!) % 10]
    }

    /// clock：出生钟表时间（按北京时间记录）；longitude 为 nil 时按钟表时间排
    /// 接口已按 lunar-swift 源码逐项核对（EightChar/Yun/DaYun/Solar 四个源文件，2026-10-30）：
    /// 属性式 year/month/day/time/taiYuan/taiXi/mingGong/shenGong；sect 为可写属性、默认 2；
    /// getYun(gender:sect:) 的运 sect 必须传 1——与服务端引擎默认一致（传 2 起运日差 2 天，金标准盘锁死）。
    static func paipan(clock: Date, gender: String, longitude: Double?) -> BaziChart {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 8 * 3600)!
        let used = longitude.map { TrueSolarTime.corrected(clock: clock, longitude: $0, calendar: cal) } ?? clock
        let c = cal.dateComponents([.year, .month, .day, .hour, .minute], from: used)
        let solar = Solar.fromYmdHms(year: c.year!, month: c.month!, day: c.day!, hour: c.hour!, minute: c.minute!)
        let ec = solar.lunar.eightChar
        ec.sect = AppSettings.baziSect  // 晚子时归日口径（设置页可调，默认 2）
        let yg = ec.year; var mg = ec.month; let dg = ec.day; var tg = ec.time
        mg = String(wuhu(yearStem: yg.first!, monthBranch: mg.last!)) + String(mg.last!)
        let dayStemForTime: Character = c.hour! == 23 ? TG[(TG.firstIndex(of: dg.first!)! + 1) % 10] : dg.first!
        tg = String(wushu(dayStem: dayStemForTime, hourBranch: tg.last!)) + String(tg.last!)
        let yun = ec.getYun(gender: gender == "M" ? 1 : 0, sect: 1)
        let dayun = yun.getDaYun().dropFirst().map { $0.ganZhi }
        let ss = yun.startSolar
        let pillars = [yg, mg, dg, tg]
        let dayStem = dg.first!
        let hide = pillars.map { BaziTables.cangGan[$0.last!]! }
        var chart = BaziChart(yearPillar: yg, monthPillar: mg, dayPillar: dg, timePillar: tg,
                         rizhu: String(dayStem),
                         taiYuan: ec.taiYuan, taiXi: ec.taiXi,
                         mingGong: ec.mingGong, shenGong: ec.shenGong,
                         qiyunDirection: yun.forward ? "顺行" : "逆行",
                         qiyunDate: String(format: "%04d-%02d-%02d", ss.year, ss.month, ss.day),
                         dayunGanZhi: dayun,
                         stemShiShen: pillars.enumerated().map { i, p in
                             i == 2 ? "日主" : BaziTables.shiShen(day: dayStem, stem: p.first!) },
                         hideGan: hide.map { $0.map { String($0) } },
                         hideShiShen: hide.map { $0.map { BaziTables.shiShen(day: dayStem, stem: $0) } },
                         diShi: pillars.map { BaziTables.diShi(day: dayStem, branch: $0.last!) },
                         naYin: pillars.map { BaziTables.naYin($0) },
                         xunKong: BaziTables.xunKong(dayPillar: dg),
                         wuxingPercents: BaziTables.wuxingPercents(pillars: pillars),
                         birthYear: c.year!, gender: gender)
        chart.siliText = sili(lunar: solar.lunar, monthBranch: mg.last!, birth: solar)
        // 预测单收据：出生时刻（钟表＋真太阳时）、农历、前后两节交节精确时刻
        chart.birthDate = clock
        chart.trueSolarDate = longitude != nil ? used : nil
        chart.longitude = longitude
        let lunar = solar.lunar
        chart.lunarText = "\(lunar.yearInGanZhi)年\(lunar.monthInChinese)月\(lunar.dayInChinese)"
        chart.prevJieQiText = Self.jieQiText(name: lunar.prevJieQi.name, solar: lunar.prevJieQi.solar)
        chart.nextJieQiText = Self.jieQiText(name: lunar.nextJieQi.name, solar: lunar.nextJieQi.solar)
        // 出生距下一节：48 小时内写小时数，否则写天数（囿廷：距冬至约 3 小时）
        let ns = lunar.nextJieQi.solar
        if let nd = Calendar.current.date(from: DateComponents(year: ns.year, month: ns.month, day: ns.day, hour: ns.hour, minute: ns.minute)) {
            let hours = nd.timeIntervalSince(clock) / 3600
            if hours >= 0, hours < 48 {
                chart.nextJieQiGapText = "距下一节\(lunar.nextJieQi.name)约 \(Int(hours.rounded())) 小时"
            } else if hours >= 48 {
                chart.nextJieQiGapText = "距下一节\(lunar.nextJieQi.name)约 \(Int((hours / 24).rounded())) 天"
            }
        }
        return chart
    }

    // 交节时刻文本：「大雪 12-06 23:17」
    static func jieQiText(name: String, solar s: Solar) -> String {
        return "\(name) \(String(format: "%02d-%02d %02d:%02d", s.month, s.day, s.hour, s.minute))"
    }

    // 划动缓存：body 每求值一次就重算全盘是卡顿主因之一；按（出生时刻＋性别＋经度＋晚子时口径）缓存，口径改了即换键
    private static var paipanCache: [String: BaziChart] = [:]
    static func cachedPaipan(clock: Date, gender: String, longitude: Double?) -> BaziChart {
        let key = "\(clock.timeIntervalSince1970)-\(gender)-\(longitude ?? 0)-\(AppSettings.baziSect)"
        if let hit = paipanCache[key] { return hit }
        let c = paipan(clock: clock, gender: gender, longitude: longitude)
        if paipanCache.count > 64 { paipanCache.removeAll() }
        paipanCache[key] = c
        return c
    }

    /// 人元司令分野（《子平真诠评注》表）：按生日距月令节气天数落段
    static func sili(lunar: Lunar, monthBranch: Character, birth: Solar) -> String {
        let segs: [Character: [(String, Int)]] = [
            "子": [("癸", 30)], "丑": [("己", 9), ("癸", 3), ("辛", 18)],
            "寅": [("戊", 7), ("丙", 7), ("甲", 16)], "卯": [("甲", 10), ("乙", 20)],
            "辰": [("乙", 9), ("癸", 3), ("戊", 18)], "巳": [("戊", 7), ("庚", 7), ("丙", 16)],
            "午": [("丙", 10), ("己", 9), ("丁", 11)], "未": [("乙", 9), ("丁", 3), ("己", 18)],
            "申": [("戊", 7), ("壬", 7), ("庚", 16)], "酉": [("庚", 10), ("辛", 20)],
            "戌": [("戊", 18), ("丁", 3), ("辛", 9)], "亥": [("戊", 7), ("甲", 7), ("壬", 16)],
        ]
        guard let seg = segs[monthBranch] else { return "" }
        let jq = lunar.prevJieQi.solar
        var cal = Calendar(identifier: .gregorian); cal.timeZone = TimeZone(secondsFromGMT: 8 * 3600)!
        let d0 = cal.date(from: DateComponents(year: jq.year, month: jq.month, day: jq.day))!
        let d1 = cal.date(from: DateComponents(year: birth.year, month: birth.month, day: birth.day))!
        let days = cal.dateComponents([.day], from: d0, to: d1).day ?? 0
        var acc = 0; var cur = seg.last!
        for sg in seg { if days < acc + sg.1 { cur = sg; break }; acc += sg.1 }
        return "\(cur.0)司令（入节 \(days) 天）"
    }

    /// 任意公历日期的日柱（流日速查；晚子时 sect=2 与排盘同口径）
    static func dayPillar(for date: Date) -> String {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 8 * 3600)!
        let c = cal.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let solar = Solar.fromYmdHms(year: c.year!, month: c.month!, day: c.day!, hour: c.hour!, minute: c.minute!)
        let ec = solar.lunar.eightChar
        ec.sect = AppSettings.baziSect
        return ec.day
    }
}

