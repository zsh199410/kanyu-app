import Foundation

// MARK: - 二十四山 / 八宫换算

enum CompassMath {
    static let mountains = ["子","癸","丑","艮","寅","甲","卯","乙","辰","巽","巳","丙","午","丁",
                            "未","坤","申","庚","酉","辛","戌","乾","亥","壬"]
    static let palaces = ["坎","艮","震","巽","离","坤","兑","乾"] // 北起顺时针，每宫45°
    static func normalize(_ deg: Double) -> Double {
        var d = deg.truncatingRemainder(dividingBy: 360)
        if d < 0 { d += 360 }
        return d
    }
    static func mountain(for deg: Double) -> String {
        let d = normalize(deg)
        let idx = Int((d + 7.5) / 15) % 24
        return mountains[idx]
    }
    static func palace(for deg: Double) -> String {
        let d = normalize(deg)
        let idx = Int((d + 22.5) / 45) % 8
        return palaces[idx]
    }
    static func format(_ deg: Double) -> String {
        deg >= 0 ? String(format: "%.1f°", normalize(deg)) : "—"
    }
    // 圆周平均：角度不能算术平均（359° 与 1° 的均值应是 0° 而非 180°）。
    // 返回均值与集中度 R（0–1，越接近 1 采样越稳）。
    static func circularMean(_ degs: [Double]) -> (mean: Double, r: Double) {
        guard !degs.isEmpty else { return (-1, 0) }
        var sx = 0.0, sy = 0.0
        for d in degs { let rad = d * .pi / 180; sx += cos(rad); sy += sin(rad) }
        let n = Double(degs.count)
        let mx = sx / n, my = sy / n
        let r = min(1.0, (mx * mx + my * my).squareRoot())
        var mean = atan2(my, mx) * 180 / .pi
        if mean < 0 { mean += 360 }
        return (mean, r)
    }
    // 最短角差（to − from，归一到 −180…180；正＝顺时针/向右转）
    static func shortestDiff(from: Double, to: Double) -> Double {
        normalize(to - from + 180) - 180
    }
    // 媒体类型中文名（导出摘要/列表共用）
    static func kindLabel(_ kind: String) -> String {
        switch kind {
        case "photo": return "照片"
        case "video": return "视频"
        case "scan3d": return "三维扫描"
        case "artrack": return "实景轨迹"
        default: return kind
        }
    }
}

// MARK: - 本地勘测引擎（离线排盘：玄空飞星＋八宅＋流年）
//
// 规则均经回源核对（2026-10-30；飞星顺逆口径 2026-11-08 按《沈氏玄空学》卷四纠错）：
// 玄空：飞行轨迹 中→乾→兑→艮→离→坎→坤→震→巽；运盘一概顺飞；山/向盘以运盘坐/向宫星入中，
//      按入中星元旦本宫中与坐/向山同元龙之山的阴阳定顺逆（阳顺阴逆），入中星为 5 时以
//      坐/向山本身阴阳论。二十四山阴阳：阳＝乾坤艮巽·甲庚丙壬·寅申巳亥，阴＝余。
// 八宅：《八宅明镜》变爻口诀——不变伏位、变上爻生气、变下爻祸害、变中爻绝命、变下中爻天医、
//      变中上爻五鬼、变上下爻六煞、三爻全变延年（已用坎宅八方表逐项验过）。
// 本引擎为「下卦」盘（不替卦），结论属流派应用层，正式断宅仍以回传数据包复核为准。

enum FengshuiEngine {
    static let displayPalaces = ["巽", "离", "坤", "震", "中", "兑", "艮", "坎", "乾"] // 南上北下
    static let flightPath = ["中", "乾", "兑", "艮", "离", "坎", "坤", "震", "巽"]
    static let palaceDirection = ["坎": "正北", "艮": "东北", "震": "正东", "巽": "东南",
                                  "离": "正南", "坤": "西南", "兑": "正西", "乾": "西北", "中": "中宫"]
    static let yangMountains: Set<String> = ["乾", "坤", "艮", "巽", "甲", "庚", "丙", "壬", "寅", "申", "巳", "亥"]
    // 三元龙（《沈氏玄空学》卷四九宫挨星掌诀）：每宫三山依次为地元／天元／人元
    static let palaceMountains: [String: [String]] = ["坎": ["壬", "子", "癸"], "艮": ["丑", "艮", "寅"], "震": ["甲", "卯", "乙"], "巽": ["辰", "巽", "巳"], "离": ["丙", "午", "丁"], "坤": ["未", "坤", "申"], "兑": ["庚", "酉", "辛"], "乾": ["戌", "乾", "亥"]]
    static let heavenMountains: Set<String> = ["子", "午", "卯", "酉", "乾", "坤", "艮", "巽"] // 天元
    static let earthMountains: Set<String> = ["辰", "戌", "丑", "未", "甲", "庚", "丙", "壬"] // 地元
    // 人元＝其余：寅申巳亥＋乙辛丁癸
    static let numberPalace: [Int: String] = [1: "坎", 2: "坤", 3: "震", 4: "巽", 5: "中", 6: "乾", 7: "兑", 8: "艮", 9: "离"] // 星数 → 洛书原宫
    // 山 → 元龙：0 地元、1 天元、2 人元
    static func yuanlong(of mountain: String) -> Int {
        if heavenMountains.contains(mountain) { return 1 }
        if earthMountains.contains(mountain) { return 0 }
        return 2
    }
    // 入中星顺逆判定（沈氏口径）：返回 (forward, by)。n 不等于 5 时 by＝n 的洛书原宫中与
    // refMountain 同元龙之山，by 阳则顺飞、阴则逆飞；n＝5 时 by＝refMountain 本身。
    static func starDirection(center n: Int, refMountain: String) -> (forward: Bool, by: String) {
        let by: String
        if n == 5 {
            by = refMountain
        } else {
            by = palaceMountains[numberPalace[n] ?? "中"]?[yuanlong(of: refMountain)] ?? refMountain
        }
        return (yangMountains.contains(by), by)
    }
    static let starNames = ["", "一白", "二黑", "三碧", "四绿", "五黄", "六白", "七赤", "八白", "九紫"]

    static func period(forYear year: Int) -> Int {
        let idx = ((year - 1864) / 20) % 9
        return (idx + 9) % 9 + 1
    }
    static func periodRange(_ p: Int) -> (Int, Int) {
        // 找 1864 起第 p 运在 1800–2200 内的最近一轮起止年
        var start = 1864 + (p - 1) * 20
        while start + 20 <= 2000 { start += 180 }
        return (start, start + 19)
    }
    // 飞星：中宫星沿轨迹布九宫，forward 顺飞递增、逆飞递减，返回 宫→星
    static func fly(center: Int, forward: Bool) -> [String: Int] {
        var out: [String: Int] = [:]
        for (i, palace) in flightPath.enumerated() {
            var v = forward ? center + i : center - i
            v = ((v - 1) % 9 + 9) % 9 + 1
            out[palace] = v
        }
        return out
    }
    struct Chart { var base: [String: Int]; var mtn: [String: Int]; var face: [String: Int] }
    static func chart(period p: Int, sitMountain: String, sitPalace: String, faceMountain: String, facePalace: String) -> Chart {
        let base = fly(center: p, forward: true)
        let mtnCenter = base[sitPalace] ?? 5
        let faceCenter = base[facePalace] ?? 5
        let mtn = fly(center: mtnCenter, forward: starDirection(center: mtnCenter, refMountain: sitMountain).forward)
        let face = fly(center: faceCenter, forward: starDirection(center: faceCenter, refMountain: faceMountain).forward)
        return Chart(base: base, mtn: mtn, face: face)
    }
    static func annualStar(year: Int) -> Int {
        // 流年入中星。2024 三碧为锚点：2024→3、2025→2、2026→1、2027→9。
        // 公式 (3 - (year-2024)) % 9，0 时取 9。lunar_python 年九星逐年复核 2023–2031 一致。
        // 2026-11-08 纠错：旧公式 9 - ((year-2024) % 9) 错位一格（2024→9、2025→8、2026→7 均为错值）。
        let s = ((3 - (year - 2024)) % 9 + 9) % 9
        return s == 0 ? 9 : s
    }
    // 旺衰（以当运论，流派应用层口径）
    static func vigor(_ star: Int, period p: Int) -> (label: String, good: Int) {
        if star == p { return ("旺气", 2) }
        if star == p % 9 + 1 { return ("生气", 1) }
        if star == (p + 7) % 9 + 1 { return ("退气", -1) }
        if star == 5 { return ("五黄煞", -2) }
        if star == 2 { return ("病符", -1) }
        return ("平稳", 0)
    }
    static let comboNotes: [String: String] = [
        "2-5": "二五交加：病符遇五黄，此宫忌动土久坐，健康留意",
        "5-2": "二五交加：病符遇五黄，此宫忌动土久坐，健康留意",
        "5-5": "五黄重临：此宫大忌动土与红色火源，宜静不宜动",
        "2-2": "病符叠加：此宫宜保持通风洁净，病人房慎选",
        "6-7": "交剑煞：口舌争竞，此宫慎置利器与争吵位",
        "7-6": "交剑煞：口舌争竞，此宫慎置利器与争吵位",
        "2-7": "二七火曜：防厨房火源与失盗，此宫慎明火",
        "7-9": "七九火旺：此宫慎火源电器，心血管人群慎居",
        "9-7": "七九火旺：此宫慎火源电器，心血管人群慎居",
        "1-6": "一六共宗：文昌官星，此宫宜书桌与办公位",
        "6-8": "六八武财：此宫宜财位与动线，利武职生意",
        "8-9": "八九喜庆财星：此宫宜客厅与门位，喜用",
        "8-6": "六八武财：此宫宜财位与动线，利武职生意",
        "9-9": "九紫重临：喜庆旺气，此宫宜门与客厅",
        "1-9": "一九桃花文昌：宜书房，桃花位慎处理",
        "9-1": "一九桃花文昌：宜书房，桃花位慎处理",
    ]

    // 组合化解要点（与知识库 09 号手册同源，L1 优先、L2 流派、L3 民俗须分清）
    static let comboRemedies: [String: String] = [
        "2-5": "化解：此宫当年忌动土钻敲、忌久坐久卧；保持通风干燥；以金泄土——置一口金属钟或一串铜钱即可（忌堆砌），宫内忌红、黄助土。",
        "5-2": "化解：此宫当年忌动土钻敲、忌久坐久卧；保持通风干燥；以金泄土——置一口金属钟或一串铜钱即可（忌堆砌），宫内忌红、黄助土。",
        "5-5": "化解：此宫大忌动土与装修，保持安静洁净，能空置最好；金属钟泄土，忌红黄；流年五黄再叠临此宫时尤其慎之。",
        "2-2": "化解：此宫保持通风采光与干燥（卫生层即正解）；不作病人久卧房；金属小件泄土为辅。",
        "6-7": "化解：此宫不放利器、不作争吵对峙位；以水通关——置静水或蓝黑色织物（流派层）；家人沟通问题回到沟通本身。",
        "7-6": "化解：此宫不放利器、不作争吵对峙位；以水通关——置静水或蓝黑色织物（流派层）；家人沟通问题回到沟通本身。",
        "2-7": "化解：此宫若为厨房，先做燃气报警、灭火器、电路复核（结构层真化解）；忌再添红色火色助势，宜金属色平衡。",
        "7-9": "化解：此宫慎大功率电器久置与明火；忌红黄助火土；保持清爽通风。",
        "9-7": "化解：此宫慎大功率电器久置与明火；忌红黄助火土；保持清爽通风。",
    ]

    // MARK: 八宅
    // 爻位自下而上 [初, 中, 上]，1=阳 0=阴
    static let trigramBits: [String: [Int]] = [
        "乾": [1, 1, 1], "坤": [0, 0, 0], "坎": [0, 1, 0], "离": [1, 0, 1],
        "震": [1, 0, 0], "巽": [0, 1, 1], "艮": [0, 0, 1], "兑": [1, 1, 0],
    ]
    static let bitsToTrigram: [[Int]: String] = Dictionary(uniqueKeysWithValues: trigramBits.map { ($0.value, $0.key) })
    // 变爻型（初/中/上哪几爻不同）→ 游年星，《八宅明镜》口诀
    static func youNianStar(diff: [Int]) -> String {
        switch diff {
        case [0, 0, 0]: return "伏位"
        case [0, 0, 1]: return "生气"
        case [1, 0, 0]: return "祸害"
        case [0, 1, 0]: return "绝命"
        case [1, 1, 0]: return "天医"
        case [0, 1, 1]: return "五鬼"
        case [1, 0, 1]: return "六煞"
        case [1, 1, 1]: return "延年"
        default: return ""
        }
    }
    static let goodStars: Set<String> = ["生气", "天医", "延年", "伏位"]
    // 宅卦（坐宫卦）→ 八方游年（键为方位宫卦名）
    static func youNian(house: String) -> [String: String] {
        guard let hb = trigramBits[house] else { return [:] }
        var out: [String: String] = [:]
        for (palace, bits) in trigramBits {
            let diff = zip(hb, bits).map { $0 == $1 ? 0 : 1 }
            out[palace] = youNianStar(diff: diff)
        }
        return out
    }
    static func mingGua(birthYear: Int, gender: String) -> String {
        let yy = birthYear % 100
        // 世纪修正（风水知识库 14 号 §二.2）：1900 年代沿用旧式，2000 年后换式，旧式直套 2000 年后会错一卦。
        // 验算：2000 男离、女乾；2022 男寄坤、女坎；2024 男震、女震；余数配卦与 5 寄规则不变。
        var r: Int
        if birthYear >= 2000 {
            r = gender == "男" ? (99 - yy) % 9 : (yy + 6) % 9
        } else {
            r = gender == "男" ? (100 - yy) % 9 : (yy - 4) % 9
        }
        r = ((r % 9) + 9) % 9
        switch r {
        case 1: return "坎"; case 2: return "坤"; case 3: return "震"; case 4: return "巽"
        case 6: return "乾"; case 7: return "兑"; case 8: return "艮"; case 0, 9: return "离"
        case 5: return gender == "男" ? "坤" : "艮"
        default: return ""
        }
    }
    static let eastFour: Set<String> = ["坎", "震", "巽", "离"]
    static func group(of gua: String) -> String { eastFour.contains(gua) ? "东四" : "西四" }
}

