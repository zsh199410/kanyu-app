// 逐年直断（P2b，2026-10-30）：生成规则已按《P2b 规则对齐稿》锁定——
// 每年四查（干支定性/引动分级 冲＞刑＞穿＞合＞破·伏吟/岁运叠加/喜忌称重），
// 重断门槛 ≥2 项强引动；六亲生死类断语 App 层硬禁（对齐稿二条）；
// 验收锚点：一家三口 2026 三个前瞻登记点，原型已验同向（午冲子/日柱自刑/换官运）。
import SwiftUI

enum YearEngine {
    struct YearReport {
        let year: Int; let gz: String; let level: String  // 关口级/主线/参考/平年
        let lines: [String]
    }
    private static let palaces = ["长辈根基", "平台与日常秩序", "自身与配偶", "子女与晚景"]
    private static let relText = ["冲": "变动冲撞", "刑": "纠缠损耗", "穿": "暗损误会",
                                  "合": "牵合缔结", "破": "破耗不和", "伏吟": "重复回响"]
    private static let ssText = ["正财": "财务与务实收获", "偏财": "机会财与人脉钱",
        "正官": "职位责任与名分", "七杀": "压力竞争与硬仗", "正印": "学习文书与贵人凭靠",
        "偏印": "专长钻研与非标机会", "食神": "输出享受与手艺变现", "伤官": "表达突破与不服管",
        "比肩": "同辈并行与独立扛事", "劫财": "合作分账与破耗风险"]

    static func dayunIndex(chart ch: BaziChart, year: Int) -> Int? {
        for i in ch.dayunGanZhi.indices where year >= ch.dayunStartYear(i) && year <= ch.dayunStartYear(i) + 9 {
            return i
        }
        return nil
    }

    static func report(chart ch: BaziChart, year: Int) -> YearReport {
        let gz = BaziChart.yearGanZhi(year)
        let dayStem = ch.rizhu.first!
        var lines: [String] = []
        // 查一＋查二：引动（取最强一条，另有 ≥穿 级的异宫引动再补一条）
        var hits: [(palace: Int, name: String, rank: Int, branch: Character)] = []
        for i in ch.pillars.indices {
            if let r = BaziTables.relationFull(gz.last!, ch.pillars[i].last!) {
                hits.append((i, r.0, r.1, ch.pillars[i].last!))
            }
        }
        hits.sort { $0.rank > $1.rank }
        let strong = hits.filter { $0.rank >= 3 }.count
        if let top = hits.first {
            var t = "流年\(gz.last!)\(top.name)\(top.branch)（\(palaces[top.palace])）：\(relText[top.name] ?? "")一线先动"
            if gz.last! == top.branch && top.name == "刑" { t += "（伏吟兼自刑）" }
            if gz.last! == top.branch && top.name == "伏吟" { t += "：自家事重复回响，忌原地打转" }
            lines.append(t + "。")
            if let second = hits.dropFirst().first(where: { $0.rank >= 3 && $0.palace != top.palace }) {
                lines.append("又\(second.name)\(second.branch)（\(palaces[second.palace])），引动不止一处。")
            }
        }
        // 查三：岁运叠加（换运/起运单列）
        var isTurn = false
        for i in ch.dayunGanZhi.indices where ch.dayunStartYear(i) == year {
            let ss = BaziTables.shiShen(day: dayStem, stem: ch.dayunGanZhi[i].first!)
            lines.append("\(i == 0 ? "起运" : "换运")之年：\(ch.dayunGanZhi[i])运开场，运干为\(ss)——\(ssText[ss] ?? "")成新十年的主课题，身份与平台易有调整。")
            isTurn = true
        }
        // 查一（干定性）
        let stemSS = BaziTables.shiShen(day: dayStem, stem: gz.first!)
        lines.append("流年天干为\(stemSS)：主\(ssText[stemSS] ?? "")。")
        // 平年兜底
        if hits.isEmpty && !isTurn {
            if let di = dayunIndex(chart: ch, year: year) {
                let dgz = ch.dayunGanZhi[di]
                let dss = BaziTables.shiShen(day: dayStem, stem: dgz.first!)
                lines.insert("无强引动：按\(dgz)运（\(dss)）的背景过日子，不必强求变化。", at: 0)
            } else {
                lines.insert("无强引动：尚在童限，按流年本身看。", at: 0)
            }
        }
        // 定级（重断门槛：强引动 ≥2，或冲/自刑落在日柱）
        let gate = strong >= 2 || (hits.first.map { $0.rank >= 5 && $0.palace == 2 } ?? false)
            || (hits.first.map { $0.name == "刑" && $0.palace == 2 && gz.last! == $0.branch } ?? false)
        let level = gate ? "关口级"
            : (hits.first.map { $0.rank >= 4 } ?? false) || isTurn ? "主线"
            : hits.isEmpty ? "平年" : "参考"
        return YearReport(year: year, gz: gz, level: level, lines: lines)
    }
}

// MARK: - 大运时间线（P1：逐年与全程两视图共用；喜忌挂 dayunFavorable，与 BaziModule 同一套口径；展示用，点按只切换选中态）
private struct DayunTimelineSection: View {
    let chart: BaziChart
    @State private var selectedID: String = ""
    var body: some View {
        let nowYear = Calendar.current.component(.year, from: Date())
        return VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceS) {
            KySectionTitle(title: "大运时间线", trailing: "喜 ✓ · 忌 × · 平无标")
            KyTimeline(
                items: chart.dayunGanZhi.indices.map { i in
                    let gz = chart.dayunGanZhi[i]
                    let startY = chart.dayunStartYear(i)
                    return KyTimelineItem(
                        id: "\(i)",
                        topText: "\(startY)",
                        mainText: gz,
                        subText: BaziTables.shiShen(day: chart.rizhu.first!, stem: gz.first!),
                        isCurrent: nowYear >= startY && nowYear <= startY + 9,
                        isFavorable: dayunFavorable(chart: chart, index: i)
                    )
                },
                selectedID: $selectedID
            )
        }
        .kyCard()
        .onAppear {
            if selectedID.isEmpty, let di = YearEngine.dayunIndex(chart: chart, year: nowYear) {
                selectedID = "\(di)"
            }
        }
    }
}

struct YearByYearView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let chart: BaziChart
    let name: String
    @State private var onlyKeyYears = false

    private var years: [Int] {
        let now = Calendar.current.component(.year, from: Date())
        if now < chart.qiyunYear {
            return Array(chart.birthYear...(chart.qiyunYear + 9))
        }
        if let di = YearEngine.dayunIndex(chart: chart, year: now) {
            let start = chart.dayunStartYear(di)
            let end = min(start + 19, chart.dayunStartYear(chart.dayunGanZhi.count - 1) + 9)
            return Array(start...end)
        }
        return Array(now...(now + 9))
    }

    private func levelStyle(_ level: String) -> (Color, Bool) {
        switch level {
        case "关口级": return (Ky.cinnabar, true)
        case "主线": return (Ky.qingdai, false)
        case "参考": return (Ky.gold, false)
        default: return (Ky.sub, false)
        }
    }

    var body: some View {
        let nowYear = Calendar.current.component(.year, from: Date())
        let displayYears = years.filter { y in
            if !onlyKeyYears { return true }
            let lv = YearEngine.report(chart: chart, year: y).level
            return lv == "关口级" || lv == "主线" || y == nowYear
        }
        ScrollView {
            LazyVStack(alignment: .leading, spacing: KanyuV6.Metric.cardGap) {
                HStack {
                    VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceXS) {
                        Text("当前运与下步运（共 \(years.count) 年）".scriptConverted)
                            .font(.system(.subheadline, design: .serif)).fontWeight(.bold).foregroundStyle(Ky.ink)
                        Text("按「冲＞刑＞穿＞合＞破·伏吟」四查定级".scriptConverted)
                            .font(.caption2).foregroundStyle(Ky.sub)
                    }
                    Spacer()
                    Button {
                        KyV6.impact(.light)
                        withAnimation(reduceMotion ? nil : KyMotion.toggle) { onlyKeyYears.toggle() }
                    } label: {
                        HStack(spacing: KanyuV6.Metric.spaceXS) {
                            Image(systemName: onlyKeyYears ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle").accessibilityHidden(true)
                            Text(onlyKeyYears ? "仅看关键年".scriptConverted : "全部年份".scriptConverted)
                        }
                        .font(.caption).fontWeight(.semibold)
                        .padding(.horizontal, KanyuV6.Metric.badgePaddingH).padding(.vertical, KanyuV6.Metric.badgePaddingV)
                        .background(onlyKeyYears ? Ky.qingdai : Ky.elevated)
                        .foregroundStyle(onlyKeyYears ? Color.white : Ky.ink)
                        .clipShape(Capsule())
                        .frame(minHeight: KanyuV6.Metric.minimumHitTarget)
                        .contentShape(Rectangle())
                    }.buttonStyle(.plain)
                    .accessibilityAddTraits(onlyKeyYears ? .isSelected : [])
                }.kyCard()

                DayunTimelineSection(chart: chart)
                AutoModuleAIPanel(title: "人生岁运", facts: ModuleAIFacts.decades(chart), rule: "本盘大运起止与干支")

                ForEach(displayYears, id: \.self) { y in
                    let r = YearEngine.report(chart: chart, year: y)
                    let isNow = (y == nowYear)
                    let st = levelStyle(r.level)
                    let age = y - chart.birthYear
                    VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceS) {
                        HStack(spacing: KanyuV6.Metric.spaceS) {
                            Text("\(String(y)) · \(r.gz)年")
                                .font(.system(.headline, design: .serif)).fontWeight(.bold)
                                .foregroundStyle(isNow ? Ky.qingdai : Ky.ink)
                            if age >= 0 {
                                Text("\(age) 岁").font(KyV2.tabular(12)).foregroundStyle(Ky.sub)
                            }
                            if isNow {
                                KyBadge(text: "今年", color: Ky.qingdai, filled: true)
                            }
                            Spacer()
                            KyBadge(text: r.level, color: st.0, filled: st.1)
                        }
                        ForEach(r.lines.indices, id: \.self) { i in
                            HStack(alignment: .top, spacing: KanyuV6.Metric.spaceS) {
                                Circle().fill(st.0).frame(width: 5, height: 5).padding(.top, 7)
                                Text(r.lines[i].scriptConverted)
                                    .font(.callout).foregroundStyle(Ky.ink).lineSpacing(KanyuV6.Typography.calloutLineSpacing)
                            }
                        }
                        // G8 小运：起运前年份补一行小运行运干支，不展开断语。
                        if let xy = XiaoYun.ganzhi(chart: chart, year: y) {
                            HStack(alignment: .top, spacing: KanyuV6.Metric.spaceS) {
                                Circle().fill(Ky.gold).frame(width: 5, height: 5).padding(.top, 7)
                                Text("小运（起运前）：\(xy) · \(y - chart.birthYear + 1) 岁（虚岁）· \(chart.qiyunDirection)——起运前以小运代大运，不展开断语。".scriptConverted)
                                    .font(.callout).foregroundStyle(Ky.ink).lineSpacing(KanyuV6.Typography.calloutLineSpacing)
                            }
                        }
                    }
                    .padding(KanyuV6.Metric.cardInset)
                    .background(isNow ? Ky.qingdai.opacity(0.06) : Ky.card)
                    .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous)
                            .stroke(isNow ? Ky.qingdai : (r.level == "关口级" ? Ky.cinnabar.opacity(0.55) : Ky.line),
                                    lineWidth: isNow || r.level == "关口级" ? 1.3 : KanyuV6.Metric.hairline)
                    )
                }
                Text("口径：逐年四查规则生成（引动分级＋岁运叠加＋干支定性），重断须 ≥2 项强引动同现；健康只给倾向、六亲生死类断语不在应用层出现。".scriptConverted)
                    .font(.caption2).foregroundStyle(Ky.sub)
            }.padding(KanyuV6.Metric.pageInset)
        }
        .background(Ky.bg)
        .navigationTitle(name.isEmpty ? "逐年直断".scriptConverted : "逐年 · ".scriptConverted + name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Ky.bg, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
    }
}

// MARK: - 逐年全程（1 岁到 88 岁）＋人生八阶段过滤导航
struct LifePlanView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let chart: BaziChart
    let name: String
    private let reps: [YearEngine.YearReport]
    private let stageList: [Stage]
    // UI 2.1 第6批：阶段与关键年筛选跨启动保留（SceneStorage）
    @SceneStorage("lifePlan.selectedStage") private var selectedStage: Int = -1   // -1 表示全阶段，0..7 表示对应阶段
    @SceneStorage("lifePlan.onlyKeyYears") private var onlyKeyYears: Bool = false

    init(chart: BaziChart, name: String) {
        self.chart = chart
        self.name = name
        self.reps = ((chart.birthYear + 1)...(chart.birthYear + 88)).map { YearEngine.report(chart: chart, year: $0) }
        self.stageList = Self.buildStages(chart: chart)
    }

    private struct Stage { let range: ClosedRange<Int>; let name: String; let theme: String }
    private static func buildStages(chart ch: BaziChart) -> [Stage] {
        var cnt: [String: Int] = [:]
        for ss in ch.stemShiShen where ss != "日主" { cnt[ss, default: 0] += 1 }
        for row in ch.hideShiShen { for ss in row { cnt[ss, default: 0] += 1 } }
        func g(_ ns: [String]) -> Int { ns.reduce(0) { $0 + (cnt[$1] ?? 0) } }
        let yin = g(["正印", "偏印"]), shi = g(["食神", "伤官"]), cai = g(["正财", "偏财"]), bi = g(["比肩", "劫财"])
        return [
            Stage(range: 1...6, name: "幼年 · 打底", theme: "以体质与性情养成为主。此阶段大运未开或初开，看护重点在先天最弱一行对应的身体一线，习惯比知识先行，规划由家长执行。"),
            Stage(range: 7...12, name: "小学 · 立规", theme: "学习习惯定型的六年。\(yin >= 2 ? "印星有靠，读书缘不差，适合早定阅读与积累的规矩。" : "印星不厚，更要靠规矩与环境托举：固定作息、固定书桌比报班重要。")"),
            Stage(range: 13...18, name: "中学 · 冲文书", theme: "升学关口集中在这六年。\(shi >= 2 ? "食伤透气，理解与表达是强项，选科往能输出的方向靠。" : "按部就班型更稳，把基础题的命中率练满，比攻难题划算。")考试年遇主线年优先全力，遇关口年先保健康与状态。"),
            Stage(range: 19...22, name: "青年 · 定方向", theme: "离家、深造或入行的分岔口。方向按解盘『事业方向』的喜用行业象选，城市按『适合方位』选；这四年选错的代价比慢一年大。"),
            Stage(range: 23...35, name: "壮年 · 成家立业", theme: "事业与婚姻的主战场。\(cai >= 2 ? "财星有根，正业与经营都有戏，" : "")大事排布看逐年：主线年推进（升职、创业、婚嫁、置业），关口年守成。\(bi >= 3 ? "合伙与借贷全程先立字据。" : "")"),
            Stage(range: 36...49, name: "中年 · 承载", theme: "上有老下有小、事业定型的十四年。重心从『冲』转到『稳』：现金流、健康、子女教育三条线并进，关口年不做杠杆与不可逆决定。"),
            Stage(range: 50...65, name: "中晚年 · 收成守成", theme: "收成的十六年：把前面积累变现为安稳——资产求稳、职位求传帮带、健康求规律。时柱所主的晚景从这阶段开始布局。"),
            Stage(range: 66...88, name: "晚年 · 安顿", theme: "以健康与陪伴为主的阶段。财务求稳不求增，居住与照护提前安排；逐年只看关口，关口年把体检与大事都提前办。"),
        ]
    }

    private func planText(level: String, age: Int) -> String {
        var base: String
        switch level {
        case "关口级": base = "守年规划：不启动不可逆的大事（借贷、担保、裸辞、大额投资先缓）；体检、保险、现金流垫厚；已在办的事求稳收尾，宁可慢一年。"
        case "主线": base = "进取规划：这是有强动象的主线年，适合主动办大事——主题看上面引动的宫位（升学／换岗／婚嫁／置业／得子），先定方案再动手，尽量年内办完。"
        case "参考": base = "小步规划：顺引动的那条线小幅推进，试错成本控制在可承受范围内，不梭哈、不借贷扩张。"
        default: base = "积累规划：平年最适合攒三样——本事（证书与技能）、钱（固定储蓄）、健康（作息与运动），把爆发留给主线年。"
        }
        if age <= 6 { base += "（幼年阶段由家长执行：以健康与习惯为主。）" }
        else if age >= 7 && age <= 18 { base += "（求学阶段：学业与状态优先，其余让路。）" }
        else if age >= 66 { base += "（晚年阶段：健康与陪伴优先，财务求稳。）" }
        return base
    }

    var body: some View {
        let stages = stageList
        let filteredReps = reps.filter { r in
            let age = r.year - chart.birthYear
            let matchStage = selectedStage < 0 || stages[selectedStage].range.contains(age)
            let matchKey = !onlyKeyYears || r.level == "关口级" || r.level == "主线"
            return matchStage && matchKey
        }

        ScrollView {
            LazyVStack(alignment: .leading, spacing: KanyuV6.Metric.spaceM) {
                // 顶部阶段与关键年筛选栏（解决 88 年超长滚动迷失痛点）
                VStack(alignment: .leading, spacing: KanyuV6.Metric.rowGap) {
                    HStack {
                        Text("人生八阶段 · 1至88岁全程推演".scriptConverted)
                            .font(.system(.headline, design: .serif)).fontWeight(.bold).foregroundStyle(Ky.ink)
                        Spacer()
                        Button {
                            KyV6.impact(.light)
                            withAnimation(reduceMotion ? nil : KyMotion.toggle) { onlyKeyYears.toggle() }
                        } label: {
                            Text(onlyKeyYears ? "仅关键年".scriptConverted : "全部年份".scriptConverted)
                                .font(.caption).fontWeight(.semibold)
                                .padding(.horizontal, KanyuV6.Metric.badgePaddingH).padding(.vertical, KanyuV6.Metric.badgePaddingV)
                                .background(onlyKeyYears ? Ky.qingdai : Ky.elevated)
                                .foregroundStyle(onlyKeyYears ? Color.white : Ky.ink)
                                .clipShape(Capsule())
                                .frame(minHeight: KanyuV6.Metric.minimumHitTarget)
                                .contentShape(Rectangle())
                        }.buttonStyle(.plain)
                        .accessibilityAddTraits(onlyKeyYears ? .isSelected : [])
                    }

                    // 选中阶段跨启动保留，恢复到靠后阶段时胶囊在屏外：自动滚入视野居中
                    ScrollViewReader { proxy in
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: KanyuV6.Metric.spaceS) {
                            Button {
                                KyV6.impact(.light)
                                withAnimation(reduceMotion ? nil : KyMotion.toggle) { selectedStage = -1 }
                            } label: {
                                Text("全部阶段 (1–88岁)".scriptConverted)
                                    .font(.caption).fontWeight(selectedStage == -1 ? .bold : .medium)
                                    .padding(.horizontal, KanyuV6.Metric.badgePaddingH).padding(.vertical, KanyuV6.Metric.badgePaddingV)
                                    .background(selectedStage == -1 ? Ky.qingdai : Ky.elevated)
                                    .foregroundStyle(selectedStage == -1 ? Color.white : Ky.ink)
                                    .clipShape(Capsule())
                                    .frame(minHeight: KanyuV6.Metric.minimumHitTarget)
                                    .contentShape(Rectangle())
                            }.buttonStyle(.plain)
                            .accessibilityAddTraits(selectedStage == -1 ? .isSelected : [])
                            .id(-1)

                            ForEach(stages.indices, id: \.self) { si in
                                let active = selectedStage == si
                                let st = stages[si]
                                Button {
                                    KyV6.impact(.light)
                                    withAnimation(reduceMotion ? nil : KyMotion.toggle) { selectedStage = si }
                                } label: {
                                    Text("\(st.name) (\(st.range.lowerBound)–\(st.range.upperBound))".scriptConverted)
                                        .font(.caption).fontWeight(active ? .bold : .medium)
                                        .padding(.horizontal, KanyuV6.Metric.badgePaddingH).padding(.vertical, KanyuV6.Metric.badgePaddingV)
                                        .background(active ? Ky.qingdai : Ky.elevated)
                                        .foregroundStyle(active ? Color.white : Ky.ink)
                                        .clipShape(Capsule())
                                        .frame(minHeight: KanyuV6.Metric.minimumHitTarget)
                                        .contentShape(Rectangle())
                                }.buttonStyle(.plain)
                                .accessibilityAddTraits(active ? .isSelected : [])
                                .id(si)
                            }
                        }
                    }
                    .onAppear {
                        if selectedStage >= -1 && selectedStage < stages.count {
                            DispatchQueue.main.async { proxy.scrollTo(selectedStage, anchor: .center) }
                        }
                    }
                    .onChange(of: selectedStage) { _, stage in
                        guard stage >= -1 && stage < stages.count else { return }
                        withAnimation(reduceMotion ? nil : KyMotion.toggle) { proxy.scrollTo(stage, anchor: .center) }
                    }
                    }
                }.kyCard()

                DayunTimelineSection(chart: chart)
                AutoModuleAIPanel(title: "人生岁运", facts: ModuleAIFacts.decades(chart), rule: "本盘大运起止与干支")

                // 阶段总纲卡（选全部时展示全部阶段总纲，选单阶段时只置顶展示该阶段总纲）
                KySectionTitle(title: "阶段总规划", trailing: selectedStage < 0 ? "八阶段全览" : stages[selectedStage].name)
                ForEach(stages.indices.filter { selectedStage < 0 || $0 == selectedStage }, id: \.self) { si in
                    let st = stages[si]
                    let keys = reps.filter { st.range.contains($0.year - chart.birthYear) && ($0.level == "关口级" || $0.level == "主线") }
                    VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceS) {
                        HStack(spacing: KanyuV6.Metric.spaceS) {
                            Text(st.name.scriptConverted).font(.system(.subheadline, design: .serif)).fontWeight(.bold).foregroundStyle(Ky.ink)
                            KyBadge(text: "\(st.range.lowerBound)–\(st.range.upperBound) 岁", color: Ky.qingdai)
                            Spacer()
                        }
                        Text(st.theme.scriptConverted).font(.callout).foregroundStyle(Ky.ink).lineSpacing(KanyuV6.Typography.calloutLineSpacing)
                        if !keys.isEmpty {
                            Text(("本阶段重点年份：" + keys.map { "\($0.year)（\($0.year - chart.birthYear)岁·\($0.level)）" }.joined(separator: "、")).scriptConverted)
                                .font(.caption).fontWeight(.medium).foregroundStyle(Ky.cinnabar)
                                .padding(KanyuV6.Metric.spaceS).frame(maxWidth: .infinity, alignment: .leading)
                                .background(Ky.cinnabar.opacity(0.07)).clipShape(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous))
                        }
                    }.kyCard()
                }

                KySectionTitle(title: "逐年细则", trailing: "当前筛选共 \(filteredReps.count) 年")
                ForEach(filteredReps.indices, id: \.self) { i in
                    let r = filteredReps[i]
                    let age = r.year - chart.birthYear
                    let di = YearEngine.dayunIndex(chart: chart, year: r.year)
                    let isGate = r.level == "关口级"
                    let isMain = r.level == "主线"
                    VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceS) {
                        HStack(spacing: KanyuV6.Metric.spaceS) {
                            Text("\(String(r.year)) · \(age) 岁 · \(r.gz)").monospacedDigit()
                                .font(.system(.headline, design: .serif)).fontWeight(.bold).foregroundStyle(Ky.ink).lineLimit(1).minimumScaleFactor(KanyuV6.Metric.minimumScaleFactor)
                            KyBadge(text: r.level, color: isGate ? Ky.cinnabar : (isMain ? Ky.qingdai : Ky.sub), filled: isGate)
                            Spacer()
                            Text(di.map { chart.dayunGanZhi[$0] + "运" } ?? "童限")
                                .font(.caption).fontWeight(.medium).foregroundStyle(Ky.sub)
                        }
                        ForEach(r.lines.indices, id: \.self) { j in
                            Text(r.lines[j].scriptConverted).font(.callout).foregroundStyle(Ky.ink).lineSpacing(KanyuV6.Typography.calloutLineSpacing)
                        }
                        // G8 小运：起运前年份补一行小运行运干支，不展开断语。
                        if let xy = XiaoYun.ganzhi(chart: chart, year: r.year) {
                            Text("小运（起运前）：\(xy) · \(age) 岁（虚岁）· \(chart.qiyunDirection)——起运前以小运代大运，不展开断语。".scriptConverted)
                                .font(.callout).foregroundStyle(Ky.ink).lineSpacing(KanyuV6.Typography.calloutLineSpacing)
                        }
                        Text(planText(level: r.level, age: age).scriptConverted)
                            .font(.caption).fontWeight(.medium).foregroundStyle(Ky.qingdai).lineSpacing(KanyuV6.Typography.captionLineSpacing).fixedSize(horizontal: false, vertical: true)
                            .padding(KanyuV6.Metric.rowGap).frame(maxWidth: .infinity, alignment: .leading)
                            .background(Ky.elevated).clipShape(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous))
                    }.kyCard()
                }
                Text("口径：逐年解说为四查规则生成（引动分级 冲＞刑＞穿＞合＞破·伏吟＋岁运叠加＋干支定性），年龄按周岁计。".scriptConverted)
                    .font(.caption2).foregroundStyle(Ky.sub)
            }.padding(KanyuV6.Metric.pageInset)
        }
        .background(Ky.bg)
        .navigationTitle(name.isEmpty ? "1–88岁全程规划".scriptConverted : "全程 · ".scriptConverted + name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Ky.bg, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
    }
}

// MARK: - G8 年度聚合（Insight 第 2 批，2026-11-09）
//
// 年度 verdict 推导规则（纯函数 annualVerdict，输入只取三样，输出只由规则表推导，
// 同一输入两次调用结果相同；Web 端实现同一规则表，两端对拍以本注释为准）：
//
// 输入：
//   months —— 连续 12 个流年的 YearReport（本年起一轮，Y…Y+11），
//     由 annualSummary 一次算出；计数只认 level 四档字符串
//     （关口级／主线／参考／平年），其余 level 字符串不计入四档；
//   dayunChanged —— 本轮 12 年内有无大运交接（起运或换运都算）；
//   chongTigang —— 报告年份的流年支冲月支（提纲为月支）。
//
// 规则表（按顺序命中第一条即停，后条不再看）：
//   1. 关口级 ≥ 3，或（冲提纲 且 关口级 ≥ 1）→「多事之年 · 守成为主」
//   2. 关口级 == 2，或 冲提纲 →「变动较多年 · 先稳后进」
//   3. 关口级 == 1，或 主线 ≥ 4 →「主线集中之年 · 抓重点、控节奏」
//   4. 大运交接 →「换运之年 · 新旧交接」
//   5. 主线 ≥ 2 →「有事可办之年 · 量力推进」
//   6. 其余 →「平稳积累之年 · 按部就班」
//
// 附注：除第 4 条外，大运交接为真时 verdict 附注另加一行交接提示；
//   冲提纲为真时 verdict 只落在第 1 或第 2 条。verdict 文案只写趋势与注意点。
//
// 手工推演示例（逐项算出，与实现逐项一致）：
//   例 1：levels＝关口级×3、主线×2、参考×4、平年×3，dayunChanged＝false，
//     chongTigang＝false → 关口级 3 → 命中规则 1 →「多事之年 · 守成为主」。
//   例 2：levels＝主线×5、参考×3、平年×4，dayunChanged＝true，
//     chongTigang＝false → 关口级 0、主线 5 → 规则 1、2 不命中，规则 3 主线 ≥ 4
//     命中 →「主线集中之年 · 抓重点、控节奏」（大运交接为真，附注另加交接提示）。
//   例 3：levels＝主线×1、参考×2、平年×9，dayunChanged＝false，
//     chongTigang＝true → 关口级 0 → 规则 1 不命中，规则 2 冲提纲命中
//     →「变动较多年 · 先稳后进」。

/// G8 年度 verdict（纯值结构；各字段均无默认值，调用方须全量传参）。
struct AnnualVerdict {
    let title: String
    let notes: [String]
    let gateCount: Int
    let mainCount: Int
    let refCount: Int
    let calmCount: Int
}

/// G8 年度聚合结果：报告年份＋连续 12 个流年报告＋verdict＋两标志。
struct AnnualSummary {
    let year: Int
    let reports: [YearEngine.YearReport]
    let verdict: AnnualVerdict
    let dayunChanged: Bool
    let chongTigang: Bool
}

extension YearEngine {
    /// G8 年度 verdict 纯函数：只读 months 的 level 计数与两标志，不读盘面、不读时间。
    static func annualVerdict(months: [YearReport], dayunChanged: Bool, chongTigang: Bool) -> AnnualVerdict {
        let gateCount = months.filter { $0.level == "关口级" }.count
        let mainCount = months.filter { $0.level == "主线" }.count
        let refCount = months.filter { $0.level == "参考" }.count
        let calmCount = months.filter { $0.level == "平年" }.count
        let countsLine = "本轮 \(months.count) 个流年：关口级 \(gateCount) 个、主线 \(mainCount) 个、参考 \(refCount) 个、平年 \(calmCount) 个。"
        var notes: [String] = [countsLine]
        let title: String
        if gateCount >= 3 || (chongTigang && gateCount >= 1) {
            title = "多事之年 · 守成为主"
            notes.append("强引动年份偏多，宜把大事拆小、分批办，留足余地。")
            notes.append("现金流与作息先垫厚，借贷、担保与不可逆的决定宜缓。")
            if chongTigang {
                notes.append("流年支冲月支（提纲），平台与日常秩序一线先有动象，宜先稳住基本盘。")
            }
        } else if gateCount == 2 || chongTigang {
            title = "变动较多年 · 先稳后进"
            notes.append("变动年份偏多，宜先稳住基本盘，再图推进。")
            if chongTigang {
                notes.append("流年支冲月支（提纲），平台与日常秩序一线先有动象，宜先稳住基本盘。")
            }
        } else if gateCount == 1 || mainCount >= 4 {
            title = "主线集中之年 · 抓重点、控节奏"
            notes.append("主线年份偏多，宜把精力集中在主线年份对应的主题上，一年只抓一两件大事。")
        } else if dayunChanged {
            title = "换运之年 · 新旧交接"
            notes.append("本轮内有大运交接，新旧运交替，宜稳不宜急，先适应新运的主题再铺开。")
        } else if mainCount >= 2 {
            title = "有事可办之年 · 量力推进"
            notes.append("主线年份可按主题量力推进，节奏上先定方案再动手。")
        } else {
            title = "平稳积累之年 · 按部就班"
            notes.append("关口级与主线年份都少，宜按大运背景积累本事、储蓄与作息，把发力留给后面的主线年。")
        }
        if dayunChanged && title != "换运之年 · 新旧交接" {
            notes.append("本轮内另有大运交接，交接年份宜多留缓冲。")
        }
        return AnnualVerdict(title: title, notes: notes, gateCount: gateCount, mainCount: mainCount, refCount: refCount, calmCount: calmCount)
    }

    /// 冲提纲：报告年份的流年支冲月支（提纲为月支）；月柱缺失时返回 false。
    static func isChongTigang(chart: BaziChart, year: Int) -> Bool {
        guard let yearBranch = BaziChart.yearGanZhi(year).last else { return false }
        guard chart.pillars.count > 1, let monthBranch = chart.pillars[1].last else { return false }
        return BaziTables.relationFull(yearBranch, monthBranch)?.0 == "冲"
    }

    /// G8 年度聚合：连续 12 个流年报告（报告年份起一轮）＋两标志＋verdict。
    /// 报告年份本身的 YearReport 为 reports[0]，直断原文一字不动。
    static func annualSummary(chart: BaziChart, year: Int) -> AnnualSummary {
        let reports = (year...(year + 11)).map { report(chart: chart, year: $0) }
        let dayunChanged = chart.dayunGanZhi.indices.contains { i in
            let start = chart.dayunStartYear(i)
            return start >= year && start <= year + 11
        }
        let chongTigang = isChongTigang(chart: chart, year: year)
        return AnnualSummary(
            year: year,
            reports: reports,
            verdict: annualVerdict(months: reports, dayunChanged: dayunChanged, chongTigang: chongTigang),
            dayunChanged: dayunChanged,
            chongTigang: chongTigang
        )
    }
}
