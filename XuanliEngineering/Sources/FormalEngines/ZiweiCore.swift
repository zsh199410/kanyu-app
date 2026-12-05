// 紫微斗数（2026-10-30 全盘并入）：安星引擎为标准法自研移植——
// 命宫/身宫/宫干/五行局/紫微定位（奇退偶进）/十四主星/十六辅星/生年四化/大限，
// 已与 iztro 参照盘（主流软件同源引擎）在 14 例上逐项对拍零差异，金标准盘锁死于 CI。
// 口径：三合派（天纪）——晚子时作当日、闰月整月归下月（工作室定版）。
// 星曜庙旺：按《全书》表校准中，本版先不标亮度（错表不如无表，校准完即并入）。
import SwiftUI
import LunarSwift

struct ZiweiPalace {
    var branch: Int                 // 子0 … 亥11
    var name: String
    var stem: String
    var majors: [(star: String, mutagen: String?)] = []
    var minors: [(star: String, mutagen: String?)] = []
    var decadal: [Int] = []         // [起岁, 止岁]
    var isBody: Bool = false
}

struct ZiweiChart {
    var mingGong: Int; var shenGong: Int
    var birthYearBranch: Int = 0; var birthYear: Int = 0; var isMale: Bool = true
    var birthLunarMonth: Int = 1; var birthHourBranch: Int = 0
    var juName: String; var juNumber: Int
    var palaces: [ZiweiPalace]      // 按地支序 子→亥
    var lunarText: String
}

enum ZiweiCore {
    static let TG = Array("甲乙丙丁戊己庚辛壬癸")
    static let DZ = Array("子丑寅卯辰巳午未申酉戌亥")
    static let naYinTable = BaziTables.naYinTable
    static let sihua: [Character: [String: String]] = [
        "甲": ["廉贞": "禄", "破军": "权", "武曲": "科", "太阳": "忌"],
        "乙": ["天机": "禄", "天梁": "权", "紫微": "科", "太阴": "忌"],
        "丙": ["天同": "禄", "天机": "权", "文昌": "科", "廉贞": "忌"],
        "丁": ["太阴": "禄", "天同": "权", "天机": "科", "巨门": "忌"],
        "戊": ["贪狼": "禄", "太阴": "权", "右弼": "科", "天机": "忌"],
        "己": ["武曲": "禄", "贪狼": "权", "天梁": "科", "文曲": "忌"],
        "庚": ["太阳": "禄", "武曲": "权", "太阴": "科", "天同": "忌"],
        "辛": ["巨门": "禄", "太阳": "权", "文曲": "科", "文昌": "忌"],
        "壬": ["天梁": "禄", "紫微": "权", "左辅": "科", "武曲": "忌"],
        "癸": ["破军": "禄", "巨门": "权", "太阴": "科", "贪狼": "忌"]]
    static let luCun: [Character: Int] = ["甲": 2, "乙": 3, "丙": 5, "丁": 6, "戊": 5, "己": 6, "庚": 8, "辛": 9, "壬": 11, "癸": 0]
    static let kui: [Character: Int] = ["甲": 1, "戊": 1, "庚": 1, "乙": 0, "己": 0, "丙": 11, "丁": 11, "辛": 6, "壬": 3, "癸": 3]
    static let yue: [Character: Int] = ["甲": 7, "戊": 7, "庚": 7, "乙": 8, "己": 8, "丙": 9, "丁": 9, "辛": 2, "壬": 5, "癸": 5]

    /// 纯函数核心（金标准测试直接调用）：农历年干/年支、农历月（闰月已按整月归下月折算）、农历日、时支序、性别
    static func compute(yearStem: Character, yearBranch: Int, month: Int, day: Int,
                        hourBranch: Int, isMale: Bool, lunarText: String = "") -> ZiweiChart {
        let ming = (2 + (month - 1) - hourBranch % 12 + 24) % 12
        let shen = (2 + (month - 1) + hourBranch) % 12
        let names = ["命宫", "兄弟", "夫妻", "子女", "财帛", "疾厄", "迁移", "仆役", "官禄", "田宅", "福德", "父母"]
        var palaceName: [Int: String] = [:]
        for i in 0..<12 { palaceName[(ming - i + 12) % 12] = names[i] }
        // 宫干（五虎遁，偏移先模 12 再模 10——子丑宫干靠此条保命）
        let startMap: [Character: Int] = ["甲": 2, "己": 2, "乙": 4, "庚": 4, "丙": 6, "辛": 6, "丁": 8, "壬": 8, "戊": 0, "癸": 0]
        let start = startMap[yearStem]!
        func stemAt(_ b: Int) -> Character { TG[(start + (b - 2 + 12) % 12) % 10] }
        // 五行局（命宫干支纳音）
        let mingGZ = String(stemAt(ming)) + String(DZ[ming])
        let nayin = naYinTable[BaziTables.gzIndex(mingGZ) / 2]
        let juMap: [Character: (String, Int)] = ["水": ("水二局", 2), "木": ("木三局", 3), "金": ("金四局", 4),
                                                 "土": ("土五局", 5), "火": ("火六局", 6)]
        let (juName, ju) = juMap[nayin.last!]!
        // 紫微定位（补足整除→基点→奇退偶进，14 例对拍定版）
        let dp = day + ((ju - day % ju) % ju)
        let steps = dp / ju
        let base = (2 + steps - 1) % 12
        let adj = dp - day
        let zw = adj % 2 == 1 ? (base - adj + 24) % 12 : (base + adj) % 12
        var majorAt: [Int: [(String, String?)]] = [:]
        let hua = sihua[yearStem]!
        func putMajor(_ star: String, _ at: Int) {
            majorAt[at, default: []].append((star, hua[star]))
        }
        for (star, off) in [("紫微", 0), ("天机", 1), ("太阳", 3), ("武曲", 4), ("天同", 5), ("廉贞", 8)] {
            putMajor(star, (zw - off + 12) % 12)
        }
        let tf = (4 - zw + 12) % 12
        for (star, off) in [("天府", 0), ("太阴", 1), ("贪狼", 2), ("巨门", 3), ("天相", 4), ("天梁", 5), ("七杀", 6), ("破军", 10)] {
            putMajor(star, (tf + off) % 12)
        }
        // 辅星（十六颗，公式均经对拍拟合定版）
        var minorAt: [Int: [(String, String?)]] = [:]
        func putMinor(_ star: String, _ at: Int) { minorAt[at, default: []].append((star, hua[star])) }
        putMinor("文昌", (10 - hourBranch + 12) % 12)
        putMinor("文曲", (4 + hourBranch) % 12)
        putMinor("左辅", (4 + month - 1) % 12)
        putMinor("右弼", (10 - (month - 1) + 12) % 12)
        let lu = luCun[yearStem]!
        putMinor("禄存", lu); putMinor("擎羊", (lu + 1) % 12); putMinor("陀罗", (lu + 11) % 12)
        putMinor("天魁", kui[yearStem]!); putMinor("天钺", yue[yearStem]!)
        putMinor("地空", (11 - hourBranch + 12) % 12)
        putMinor("地劫", (11 + hourBranch) % 12)
        let grp: Int = { switch yearBranch { case 8, 0, 4: return 0; case 2, 6, 10: return 1
            case 5, 9, 1: return 2; default: return 3 } }()
        putMinor("天马", [2, 8, 11, 5][grp])
        putMinor("火星", ([2, 1, 3, 9][grp] + hourBranch) % 12)
        putMinor("铃星", ((grp == 1 ? 3 : 10) + hourBranch) % 12)
        let luan = (3 - yearBranch + 12) % 12
        putMinor("红鸾", luan); putMinor("天喜", (luan + 6) % 12)
        // 大限（阳男阴女顺，阴男阳女逆）
        let yang = TG.firstIndex(of: yearStem)! % 2 == 0
        let forward = (yang && isMale) || (!yang && !isMale)
        var decAt: [Int: [Int]] = [:]
        for k in 0..<12 {
            let pb = forward ? (ming + k) % 12 : (ming - k + 12) % 12
            decAt[pb] = [ju + 10 * k, ju + 10 * k + 9]
        }
        var palaces: [ZiweiPalace] = []
        for b in 0..<12 {
            palaces.append(ZiweiPalace(branch: b, name: palaceName[b]!, stem: String(stemAt(b)),
                                       majors: majorAt[b] ?? [], minors: minorAt[b] ?? [],
                                       decadal: decAt[b] ?? [], isBody: b == shen))
        }
        return ZiweiChart(mingGong: ming, shenGong: shen, birthYearBranch: yearBranch, isMale: isMale,
                          birthLunarMonth: month, birthHourBranch: hourBranch, juName: juName, juNumber: ju,
                          palaces: palaces, lunarText: lunarText)
    }
}

extension ZiweiCore {
    /// 某宫宫干四化表 [(星, 化)]（禄权科忌序）
    static func mutagens(ofStem stem: String) -> [(star: String, kind: String)] {
        guard let tab = sihua[Character(stem)] else { return [] }
        let order = ["禄", "权", "科", "忌"]
        return tab.map { (star: $0.key, kind: $0.value) }.sorted { order.firstIndex(of: $0.kind)! < order.firstIndex(of: $1.kind)! }
    }
    /// 星所在宫（地支序）
    static func palaceOf(_ ch: ZiweiChart, star: String) -> ZiweiPalace? {
        ch.palaces.first { p in p.majors.contains { $0.star == star } || p.minors.contains { $0.star == star } }
    }
    /// 自化：宫干四化恰落本宫的星
    static func selfTransforms(_ ch: ZiweiChart) -> [Int: [String]] {
        var out: [Int: [String]] = [:]
        for p in ch.palaces {
            let own = Set(p.majors.map { $0.star } + p.minors.map { $0.star })
            let hits = mutagens(ofStem: p.stem).filter { own.contains($0.star) }.map { "自化\($0.kind)" }
            if !hits.isEmpty { out[p.branch] = hits }
        }
        return out
    }
    /// 飞化：某宫宫干四化各飞入哪宫
    static func flyFrom(_ ch: ZiweiChart, branch: Int) -> [(kind: String, star: String, target: String)] {
        let p = ch.palaces[branch]
        return mutagens(ofStem: p.stem).map { m in
            (kind: m.kind, star: m.star, target: palaceOf(ch, star: m.star)?.name ?? "—")
        }
    }
    /// 小限起宫（生年三合局定：水局戌/火局辰/金局未/木局丑；男顺女逆，虚岁行）
    static func xiaoxian(birthYearBranch: Int, age: Int, isMale: Bool) -> Int {
        let triadStart: [Int: Int] = [0: 10, 4: 10, 8: 10, 2: 4, 6: 4, 10: 4, 5: 7, 9: 7, 1: 7, 11: 1, 3: 1, 7: 1]
        let start = triadStart[birthYearBranch] ?? 0
        let step = (age - 1) * (isMale ? 1 : -1)
        return ((start + step) % 12 + 12) % 12
    }
    /// 斗君（流月命宫基准）：生年支宫逆数生月、顺数生时；逐年顺进一宫（iztro 三例拟合验证）
    static func doujun(_ ch: ZiweiChart, year: Int) -> Int {
        let base = ch.birthYearBranch - (ch.birthLunarMonth - 1) + ch.birthHourBranch
        return ((base + (year - ch.birthYear)) % 12 + 12) % 12
    }
    static func monthPalace(_ ch: ZiweiChart, year: Int, lunarMonth: Int) -> Int {
        ((doujun(ch, year: year) + (lunarMonth - 1)) % 12 + 12) % 12
    }
    /// 流年宫名（流年命宫落在年支宫，宫名逆行序）
    static func yearNames(yearBranch: Int) -> [Int: String] {
        let names = ["命宫", "兄弟", "夫妻", "子女", "财帛", "疾厄", "迁移", "仆役", "官禄", "田宅", "福德", "父母"]
        var out: [Int: String] = [:]
        for b in 0..<12 { out[b] = names[((yearBranch - b) % 12 + 12) % 12] }
        return out
    }
}

enum ZiweiEngine {
    /// 适配层：钟表时间＋经度（真太阳时）→ 农历字段 → 核心。晚子时作当日（时支子、日不进位，与八字 sect=2 同调）
    static func chart(clock: Date, gender: String, longitude: Double?) -> ZiweiChart {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 8 * 3600)!
        let used = longitude.map { TrueSolarTime.corrected(clock: clock, longitude: $0, calendar: cal) } ?? clock
        let c = cal.dateComponents([.year, .month, .day, .hour, .minute], from: used)
        let solar = Solar.fromYmdHms(year: c.year!, month: c.month!, day: c.day!, hour: c.hour!, minute: c.minute!)
        let lunar = solar.lunar
        let rawMonth = lunar.month
        let leap = rawMonth < 0
        let month = leap ? (AppSettings.ziweiLeapNext ? min(abs(rawMonth) + 1, 12) : abs(rawMonth)) : rawMonth   // 闰月归属（设置页可调，默认归下月）
        let yearStem = ZiweiCore.TG[lunar.yearGanIndex % 10]
        let yearBranch = lunar.yearZhiIndex % 12
        let hourBranch = ((c.hour! + 1) / 2) % 12
        let text = "农历 \(lunar.year) 年\(leap ? "闰" : "")\(abs(rawMonth)) 月 \(lunar.day) 日 · \(ZiweiCore.DZ[hourBranch])时"
        if AppSettings.ziweiLateZiNext && c.hour! >= 23 {
            let nd = used.addingTimeInterval(86400)
            let nc = cal.dateComponents([.year, .month, .day], from: nd)
            let nl = Solar.fromYmdHms(year: nc.year!, month: nc.month!, day: nc.day!, hour: 0, minute: 30).lunar
            let nMonth = nl.month < 0 ? (AppSettings.ziweiLeapNext ? min(abs(nl.month) + 1, 12) : abs(nl.month)) : nl.month
            var ch = ZiweiCore.compute(yearStem: ZiweiCore.TG[nl.yearGanIndex % 10], yearBranch: nl.yearZhiIndex % 12,
                                       month: nMonth, day: nl.day, hourBranch: 0,
                                       isMale: gender == "M", lunarText: text + "（晚子时作次日）")
            ch.birthYear = c.year!
            return ch
        }
        var ch = ZiweiCore.compute(yearStem: yearStem, yearBranch: yearBranch, month: month,
                                 day: lunar.day, hourBranch: hourBranch,
                                 isMale: gender == "M", lunarText: text)
        ch.birthYear = c.year!
        return ch
    }

    // 划动缓存：与八字同理，按（出生时刻＋性别＋经度＋闰月/晚子时口径）缓存
    private static var chartCache: [String: ZiweiChart] = [:]
    static func cachedChart(clock: Date, gender: String, longitude: Double?) -> ZiweiChart {
        let key = "\(clock.timeIntervalSince1970)-\(gender)-\(longitude ?? 0)-\(AppSettings.ziweiLeapNext)-\(AppSettings.ziweiLateZiNext)"
        if let hit = chartCache[key] { return hit }
        let c = chart(clock: clock, gender: gender, longitude: longitude)
        if chartCache.count > 64 { chartCache.removeAll() }
        chartCache[key] = c
        return c
    }
}

