// 玄理阁五图 UI 第二批 · 八字页（Build 670）
// 参考图 goals/app/hidden_files/ui-reference-20261217/02-bazi.jpg。
// 只换视觉与信息排布：数据全部取现有 BaziChart /
// InterpretEngine.posterXiJi，不改排盘与喜忌口径。
// 参考图的五行环形图百分比与强弱 76/100 不照抄（假精确禁令）：
// 五行改五色条形+定性标签，强弱改偏旺/中和/偏弱定性+条。
import SwiftUI
import UIKit

// MARK: - 头图标题区（复用 669 山水素材，缺失渐变兜底）
struct BaziXuanHeader: View {
    var body: some View {
        ZStack(alignment: .leading) {
            if let ui = HomeXuanligeView.bundledImage("xuan-home-hero") {
                Image(uiImage: ui)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity,
                           minHeight: KanyuV6.Xuan.baziHeroHeight,
                           maxHeight: KanyuV6.Xuan.baziHeroHeight)
                    .clipped()
                    .accessibilityHidden(true)
            } else {
                LinearGradient(colors: [KanyuV6.Xuan.riceGold,
                                        KanyuV6.Xuan.pine.opacity(0.35)],
                               startPoint: .topLeading,
                               endPoint: .bottomTrailing)
                    .accessibilityHidden(true)
            }
            LinearGradient(colors: [Ky.bg.opacity(0.85), Ky.bg.opacity(0)],
                           startPoint: .leading, endPoint: .trailing)
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 10) {
                    ZStack {
                        Circle().fill(KanyuV6.Xuan.pineDeep)
                        Image(systemName: "bird.fill")
                            .font(.title3)
                            .foregroundStyle(KanyuV6.Xuan.creamCard)
                    }
                    .frame(width: 52, height: 52)
                    .overlay(Circle().stroke(KanyuV6.Xuan.goldLine, lineWidth: 1.5))
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 8) {
                            Text("八字".scriptConverted)
                                .font(.system(.largeTitle, design: .serif))
                                .fontWeight(.bold)
                                .foregroundStyle(Ky.ink)
                            Text("命理排盘 · 深度解读".scriptConverted)
                                .font(.caption).fontWeight(.semibold)
                                .foregroundStyle(KanyuV6.Xuan.creamCard)
                                .padding(.horizontal, 10).padding(.vertical, 4)
                                .background(KanyuV6.Xuan.pine)
                                .clipShape(Capsule())
                        }
                        Text("以生辰八字，洞悉命局格局、运势起伏".scriptConverted)
                            .font(.subheadline)
                            .foregroundStyle(Ky.sub)
                    }
                }
            }
            .padding(.leading, 4)
        }
        .frame(height: KanyuV6.Xuan.baziHeroHeight)
        .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Xuan.gridCardRadius,
                                    style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("八字，命理排盘深度解读")
    }
}

// MARK: - 专业/白话切换 + 日主命格格局喜忌条 + 页签
struct BaziXuanOverview: View {
    let chart: BaziChart
    @Binding var proMode: Bool
    var onJump: (String) -> Void
    @State private var tab = 0

    private var xj: (xi: [Int], ji: [Int], neutral: [Int], level: String, tongDang: Double, tiaoHou: [Int]) {
        InterpretEngine.posterXiJi(chart: chart)
    }
    private var wxNames: [String] { ["木", "火", "土", "金", "水"] }
    private var geName: String {
        let benQi = BaziTables.cangGan[chart.monthPillar.last!]?.first ?? "甲"
        let ss = BaziTables.shiShen(day: chart.rizhu.first!, stem: benQi)
        if ss == "比肩" { return "建禄格" }
        if ss == "劫财" {
            return (BaziTables.wx[chart.rizhu.first!]?.1 == 1) ? "羊刃格" : "月劫格"
        }
        return "\(ss)格"
    }
    private func names(_ idx: [Int]) -> String {
        idx.isEmpty ? "—" : idx.map { wxNames[$0] }.joined(separator: "、")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            modeToggle
            summaryStrip
            tabBar
        }
    }

    private var modeToggle: some View {
        HStack(spacing: 0) {
            toggleButton(title: "专业解读", icon: "graduationcap.fill", on: proMode) {
                proMode = true
            }
            toggleButton(title: "白话解读", icon: "book.fill", on: !proMode) {
                proMode = false
            }
        }
        .padding(4)
        .background(KanyuV6.Xuan.creamCard)
        .clipShape(Capsule())
        .overlay(Capsule().stroke(KanyuV6.Xuan.goldLine.opacity(0.6), lineWidth: 1))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("解读密度，当前\(proMode ? "专业" : "白话")")
    }

    private func toggleButton(title: String, icon: String, on: Bool,
                              action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                Text(title.scriptConverted).fontWeight(.semibold)
            }
            .font(.subheadline)
            .foregroundStyle(on ? KanyuV6.Xuan.creamCard : Ky.ink)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 9)
            .background(on ? KanyuV6.Xuan.pine : Color.clear)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? [.isSelected] : [])
    }

    private var summaryStrip: some View {
        let dayEl = KyV2.element(ofChar: chart.rizhu.first!)
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 8) {
                summaryCell(label: "日主", value: "\(chart.rizhu)\(dayEl)", tone: .plain)
                summaryCell(label: "命格", value: geName, tone: .plain)
                summaryCell(label: "格局", value: BaziTables.dominantShiShen(chart: chart), tone: .plain)
            }
            HStack(alignment: .top, spacing: 8) {
                summaryCell(label: "用神",
                            value: xj.level == "中和" ? "流通" : names(Array(xj.xi.prefix(1))),
                            tone: .good)
                summaryCell(label: "喜神", value: names(xj.xi), tone: .good)
                summaryCell(label: "忌神", value: names(xj.ji), tone: .bad)
            }
            Text("命格为月令本气候选，喜忌为扶抑初判＋调候优先，与下方速览卡同口径。".scriptConverted)
                .font(.caption2).foregroundStyle(Ky.sub)
        }
        .padding(14)
        .background(KanyuV6.Xuan.creamCard)
        .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Xuan.gridCardRadius,
                                    style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: KanyuV6.Xuan.gridCardRadius,
                                  style: .continuous)
            .stroke(KanyuV6.Xuan.goldLine.opacity(0.55), lineWidth: 1))
    }

    private enum Tone { case plain, good, bad }
    private func summaryCell(label: String, value: String, tone: Tone) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label.scriptConverted)
                .font(.caption).fontWeight(.semibold)
                .foregroundStyle(tone == .plain ? Ky.ink : KanyuV6.Xuan.creamCard)
                .padding(.horizontal, 10).padding(.vertical, 3)
                .background(tone == .plain ? KanyuV6.Xuan.riceGold
                            : (tone == .good ? KanyuV6.Xuan.pine : KanyuV6.Xuan.sealRed))
                .clipShape(Capsule())
            Text(value.scriptConverted)
                .font(.system(.headline, design: .serif)).fontWeight(.bold)
                .foregroundStyle(Ky.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label)：\(value)")
    }

    private var tabBar: some View {
        let tabs: [(String, String)] = [
            ("八字排盘", "bazi.plateCard"),
            ("命局分析", "bazi.summary"),
            ("大运流年", "bazi.dayun"),
            ("十神关系", "bazi.plateCard"),
            ("五行详解", "bazi.wuxing"),
            ("综合论断", "bazi.summary"),
        ]
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                ForEach(tabs.indices, id: \.self) { i in
                    Button {
                        tab = i
                        onJump(tabs[i].1)
                    } label: {
                        Text(tabs[i].0.scriptConverted)
                            .font(.subheadline)
                            .fontWeight(tab == i ? .bold : .regular)
                            .foregroundStyle(tab == i ? KanyuV6.Xuan.creamCard : Ky.ink)
                            .padding(.horizontal, 14).padding(.vertical, 8)
                            .background(tab == i ? KanyuV6.Xuan.pine : Color.clear)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(tab == i ? [.isSelected] : [])
                }
            }
            .padding(4)
        }
        .background(KanyuV6.Xuan.creamCard)
        .clipShape(Capsule())
        .overlay(Capsule().stroke(KanyuV6.Xuan.goldLine.opacity(0.6), lineWidth: 1))
    }
}

// MARK: - 五行分布：五色条形 + 定性（不显百分比）
struct BaziXuanWuxing: View {
    let chart: BaziChart

    private func stateLabel(_ p: Double) -> String {
        if p >= 32 { return "偏旺" }
        if p >= 22 { return "得势" }
        if p >= 12 { return "中和" }
        if p >= 3 { return "偏弱" }
        return "缺显"
    }

    var body: some View {
        let pct = chart.wuxingPercents
        let rows = min(KyV2.wuxingNames.count, pct.count)
        let maxP = max(pct.max() ?? 1, 1)
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "wind").foregroundStyle(KanyuV6.Xuan.goldLine)
                Text("五行分布".scriptConverted)
                    .font(.system(.headline, design: .serif)).fontWeight(.bold)
                    .foregroundStyle(Ky.ink)
                Spacer()
                Text("条长只比相对强弱".scriptConverted)
                    .font(.caption2).foregroundStyle(Ky.sub)
            }
            ForEach(0..<rows, id: \.self) { i in
                HStack(spacing: 10) {
                    Text(KyV2.wuxingNames[i])
                        .font(.system(.subheadline, design: .serif)).fontWeight(.bold)
                        .foregroundStyle(KyV2.wuxingColors[i])
                        .frame(width: 28, height: 28)
                        .background(KyV2.wuxingColors[i].opacity(0.14))
                        .clipShape(RoundedRectangle(cornerRadius: 7))
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 6)
                                .fill(Ky.line.opacity(0.4))
                            RoundedRectangle(cornerRadius: 6)
                                .fill(LinearGradient(
                                    colors: [KyV2.wuxingColors[i].opacity(0.8),
                                             KyV2.wuxingColors[i]],
                                    startPoint: .leading, endPoint: .trailing))
                                .frame(width: max(6, geo.size.width
                                                  * CGFloat(min(max(pct[i], 0), maxP) / maxP)))
                        }
                    }
                    .frame(height: 12)
                    Text(stateLabel(pct[i]).scriptConverted)
                        .font(.caption).fontWeight(.semibold)
                        .foregroundStyle(Ky.ink)
                        .frame(width: 40, alignment: .trailing)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(KyV2.wuxingNames[i])行\(stateLabel(pct[i]))")
            }
            Text("计法：天干＋藏干加权（本气重、中余气轻）；只说明分布，强弱取用仍以月令提纲与通根为纲。".scriptConverted)
                .font(.caption2).foregroundStyle(Ky.sub)
        }
        .padding(14)
        .background(KanyuV6.Xuan.creamCard)
        .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Xuan.gridCardRadius,
                                    style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: KanyuV6.Xuan.gridCardRadius,
                                  style: .continuous)
            .stroke(KanyuV6.Xuan.goldLine.opacity(0.55), lineWidth: 1))
    }
}

// MARK: - 日主强弱：定性 + 条（不显分数）
struct BaziXuanStrength: View {
    let chart: BaziChart

    var body: some View {
        let xj = InterpretEngine.posterXiJi(chart: chart)
        let label = xj.level == "偏强" ? "偏旺" : xj.level
        let dayEl = KyV2.element(ofChar: chart.rizhu.first!)
        let monthBranch = String(chart.monthPillar.last!)
        let frac = min(max(xj.tongDang / 100, 0.04), 1)
        let note: String
        switch xj.level {
        case "偏强":
            note = "日主偏旺，宜泄耗制化，喜克泄耗之行，忌再生扶。"
        case "偏弱":
            note = "日主偏弱，宜生扶为援，喜印比，忌克泄耗再压。"
        default:
            note = "同党异党接近，贵在流通，哪一行堵住就疏哪一行。"
        }
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text("日主强弱".scriptConverted)
                    .font(.system(.headline, design: .serif)).fontWeight(.bold)
                    .foregroundStyle(Ky.ink)
                Text("日主：\(chart.rizhu)\(dayEl)｜月令：\(monthBranch)月".scriptConverted)
                    .font(.caption).foregroundStyle(Ky.sub)
                Spacer()
                Text(label.scriptConverted)
                    .font(.system(.title3, design: .serif)).fontWeight(.bold)
                    .foregroundStyle(KanyuV6.Xuan.sealRed)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 8).fill(Ky.line.opacity(0.4))
                    RoundedRectangle(cornerRadius: 8)
                        .fill(LinearGradient(colors: [KanyuV6.Xuan.pineDeep,
                                                      KanyuV6.Xuan.pine],
                                             startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(10, geo.size.width * CGFloat(frac)))
                }
            }
            .frame(height: 16)
            .accessibilityHidden(true)
            Text(note.scriptConverted)
                .font(.subheadline).foregroundStyle(Ky.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .background(KanyuV6.Xuan.creamCard)
        .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Xuan.gridCardRadius,
                                    style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: KanyuV6.Xuan.gridCardRadius,
                                  style: .continuous)
            .stroke(KanyuV6.Xuan.goldLine.opacity(0.55), lineWidth: 1))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("日主强弱：\(label)。\(note)")
    }
}

// MARK: - 大运横滑卡（当前高亮，点选同步下方岁运推演）
struct BaziXuanDayunStrip: View {
    let chart: BaziChart
    @Binding var selectedDayun: Int

    var body: some View {
        let thisYear = Calendar.current.component(.year, from: Date())
        let current = chart.dayunGanZhi.indices.first {
            let s = chart.dayunStartYear($0)
            return thisYear >= s && thisYear < s + 10
        }
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text("大运".scriptConverted)
                    .font(.system(.headline, design: .serif)).fontWeight(.bold)
                    .foregroundStyle(Ky.ink)
                Text("（十年一运，\(chart.qiyunDirection)）".scriptConverted)
                    .font(.caption).foregroundStyle(Ky.sub)
                Spacer()
                if let c = current {
                    Text("当前大运：\(chart.dayunGanZhi[c])".scriptConverted)
                        .font(.caption).fontWeight(.semibold)
                        .foregroundStyle(Ky.ink)
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(KanyuV6.Xuan.riceGold)
                        .clipShape(Capsule())
                }
            }
            if chart.dayunGanZhi.isEmpty {
                Text("暂无大运资料，请核对人物档案。".scriptConverted)
                    .font(.subheadline).foregroundStyle(Ky.sub)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(chart.dayunGanZhi.indices, id: \.self) { i in
                            dayunCard(i: i, isCurrent: current == i, thisYear: thisYear)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }

    private func dayunCard(i: Int, isCurrent: Bool, thisYear: Int) -> some View {
        let start = chart.dayunStartYear(i)
        let age0 = max(0, start - chart.birthYear)
        let selected = selectedDayun == i
        return Button { selectedDayun = i } label: {
            VStack(spacing: 4) {
                if isCurrent {
                    Text("当前大运".scriptConverted)
                        .font(.caption2).fontWeight(.bold)
                        .foregroundStyle(KanyuV6.Xuan.creamCard)
                        .padding(.horizontal, 8).padding(.vertical, 2)
                        .background(KanyuV6.Xuan.goldLine)
                        .clipShape(Capsule())
                }
                Text(chart.dayunGanZhi[i])
                    .font(.system(.title3, design: .serif)).fontWeight(.bold)
                    .foregroundStyle(isCurrent ? KanyuV6.Xuan.sealRed : Ky.ink)
                Text("\(String(start)) – \(String(start + 10))")
                    .font(.caption2).foregroundStyle(Ky.sub)
                Text("（\(age0) – \(age0 + 10)岁）".scriptConverted)
                    .font(.caption2).foregroundStyle(Ky.sub)
            }
            .frame(minWidth: KanyuV6.Xuan.dayunCardWidth)
            .padding(.vertical, 10).padding(.horizontal, 8)
            .background(isCurrent ? KanyuV6.Xuan.riceGold : KanyuV6.Xuan.creamCard)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(selected ? KanyuV6.Xuan.pine : KanyuV6.Xuan.goldLine.opacity(0.55),
                        lineWidth: selected ? 2 : 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(chart.dayunGanZhi[i])运，\(String(start))至\(String(start + 10))年\(isCurrent ? "，当前大运" : "")")
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }
}

// MARK: - 底部三按钮（生成/复制 AI 提示词 + 查看完整解读）
struct BaziXuanBottomButtons: View {
    let chart: BaziChart
    let name: String
    var verificationOwnerID: String? = nil
    @State private var copied = false

    private var promptText: String {
        let dy = chart.dayunGanZhi.enumerated()
            .map { "\(chart.dayunStartYear($0.offset)) \($0.element)" }
            .joined(separator: "、")
        return """
        请按子平法解读以下八字，只依据盘面事实，不编造：
        四柱：\(chart.pillars.joined(separator: " "))（年/月/日/时）
        日主：\(chart.rizhu)；命宫：\(chart.mingGong)；身宫：\(chart.shenGong)；旬空：\(chart.xunKong)
        起运：\(chart.qiyunDate)（\(chart.qiyunDirection)）；大运：\(dy)
        请分格局、喜忌、六亲、事业、财运、岁运六节，每节先给结论再给盘面依据。
        """
    }

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Button {
                    UIPasteboard.general.string = promptText
                    copied = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "sparkles")
                        Text((copied ? "已生成并复制" : "生成 AI 提示词").scriptConverted)
                            .fontWeight(.semibold)
                    }
                    .font(.subheadline)
                    .foregroundStyle(KanyuV6.Xuan.creamCard)
                    .frame(maxWidth: .infinity).padding(.vertical, 13)
                    .background(KanyuV6.Xuan.pine)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                Button {
                    UIPasteboard.general.string = promptText
                    copied = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: copied ? "checkmark.circle.fill" : "doc.on.doc")
                        Text("复制提示词".scriptConverted).fontWeight(.semibold)
                    }
                    .font(.subheadline)
                    .foregroundStyle(Ky.ink)
                    .frame(maxWidth: .infinity).padding(.vertical, 13)
                    .background(KanyuV6.Xuan.creamCard)
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(KanyuV6.Xuan.goldLine.opacity(0.7), lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
            NavigationLink {
                InterpretView(chart: chart, name: name,
                              verificationOwnerID: verificationOwnerID)
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "book.fill")
                    Text("查看完整解读".scriptConverted).fontWeight(.bold)
                }
                .font(.subheadline)
                .foregroundStyle(KanyuV6.Xuan.creamCard)
                .frame(maxWidth: .infinity).padding(.vertical, 13)
                .background(KanyuV6.Xuan.sealRed)
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
    }
}
