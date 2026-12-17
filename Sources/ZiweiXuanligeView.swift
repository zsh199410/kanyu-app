// 玄理阁五图 UI 第三批 · 紫微页（Build 671）
// 参考图 goals/app/hidden_files/ui-reference-20261217/03-ziwei.jpg。
// 恒紫：星空紫头图+鎏金。只换视觉与信息排布：数据全部取现有
// ZiweiChart / ZiweiCore / ZiweiReading，不改安星口径。
// 命宫详解的格局/命格/特质只写盘面实算与星曜性情库原文，
// 不编造「尊贵稳重」式断语；无假分数。
import SwiftUI
import UIKit
import LunarSwift

// MARK: - 头图标题区（星空紫素材，缺失渐变兜底）+ 分享/更多
struct ZiweiXuanHeader: View {
    let chart: ZiweiChart?
    let name: String

    private var shareText: String {
        guard let ch = chart else { return "紫微斗数 · 三术合参" }
        let ming = ch.palaces[ch.mingGong]
        let stars = ming.majors.isEmpty ? "无主星（借对宫）"
            : ming.majors.map { $0.star }.joined(separator: "、")
        return "紫微斗数\(name.isEmpty ? "" : " · \(name)")：\(ch.juName)，命宫在\(ming.stem)\(ZiweiCore.DZ[ming.branch])，主星\(stars)。\(ch.lunarText)"
    }

    var body: some View {
        ZStack(alignment: .leading) {
            if let ui = HomeXuanligeView.bundledImage("xuan-ziwei-hero") {
                Image(uiImage: ui)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity,
                           minHeight: KanyuV6.Xuan.ziweiHeroHeight,
                           maxHeight: KanyuV6.Xuan.ziweiHeroHeight)
                    .clipped()
                    .accessibilityHidden(true)
            } else {
                LinearGradient(colors: [KanyuV6.Xuan.ziweiDeep,
                                        KanyuV6.Xuan.ziweiViolet],
                               startPoint: .topLeading,
                               endPoint: .bottomTrailing)
                    .accessibilityHidden(true)
            }
            LinearGradient(colors: [KanyuV6.Xuan.ziweiDeep.opacity(0.72),
                                    KanyuV6.Xuan.ziweiDeep.opacity(0)],
                           startPoint: .leading, endPoint: .trailing)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 10) {
                    ZStack {
                        Circle().fill(KanyuV6.Xuan.ziweiDeep.opacity(0.85))
                        Image(systemName: "sparkles")
                            .font(.title3)
                            .foregroundStyle(KanyuV6.Xuan.ziweiGold)
                    }
                    .frame(width: 52, height: 52)
                    .overlay(Circle().stroke(KanyuV6.Xuan.ziweiGold, lineWidth: 1.5))
                    VStack(alignment: .leading, spacing: 3) {
                        Text("紫微斗数".scriptConverted)
                            .font(.system(.largeTitle, design: .serif))
                            .fontWeight(.bold)
                            .foregroundStyle(KanyuV6.Xuan.ziweiCream)
                        Text("命盘 · 星曜 · 格局 · 运势".scriptConverted)
                            .font(.subheadline)
                            .foregroundStyle(KanyuV6.Xuan.ziweiCream.opacity(0.85))
                    }
                    Spacer(minLength: 0)
                    VStack(spacing: 8) {
                        ShareLink(item: shareText) {
                            headerRoundButton(icon: "square.and.arrow.up", label: "分享")
                        }
                        .accessibilityLabel("分享紫微盘摘要")
                        Menu {
                            NavigationLink { CaliberSettingsView() } label: {
                                Label("排盘口径设置".scriptConverted, systemImage: "slider.horizontal.3")
                            }
                            if let ch = chart {
                                NavigationLink { ZiweiPosterSheetView(chart: ch, name: name) } label: {
                                    Label("紫微命盘海报导出".scriptConverted, systemImage: "photo.artframe")
                                }
                            }
                        } label: {
                            headerRoundButton(icon: "ellipsis", label: "更多")
                        }
                        .accessibilityLabel("更多")
                    }
                }
                if let ch = chart {
                    Text("\(ch.juName) · 命宫\(ch.palaces[ch.mingGong].stem)\(ZiweiCore.DZ[ch.mingGong]) · \(ch.lunarText)".scriptConverted)
                        .font(.caption).fontWeight(.semibold)
                        .foregroundStyle(KanyuV6.Xuan.ziweiCream)
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(KanyuV6.Xuan.ziweiDeep.opacity(0.65))
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(KanyuV6.Xuan.ziweiGold.opacity(0.7), lineWidth: 0.8))
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
        }
        .frame(height: KanyuV6.Xuan.ziweiHeroHeight)
        .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Xuan.gridCardRadius,
                                    style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: KanyuV6.Xuan.gridCardRadius,
                                  style: .continuous)
            .stroke(KanyuV6.Xuan.ziweiGold.opacity(0.55), lineWidth: 1))
    }

    private func headerRoundButton(icon: String, label: String) -> some View {
        VStack(spacing: 1) {
            Image(systemName: icon).font(.caption).fontWeight(.semibold)
            Text(label.scriptConverted).font(.caption2)
        }
        .foregroundStyle(KanyuV6.Xuan.ziweiCream)
        .frame(width: 46, height: 46)
        .background(KanyuV6.Xuan.ziweiDeep.opacity(0.55))
        .clipShape(Circle())
        .overlay(Circle().stroke(KanyuV6.Xuan.ziweiGold.opacity(0.75), lineWidth: 1))
    }
}

// MARK: - 页签 + 盘式 + 十二宫圆盘 + 详解 + 三卡 + 通俗解读 + 三按钮
struct ZiweiXuanOverview: View {
    let chart: ZiweiChart
    let name: String
    var onJump: (String) -> Void
    @State private var tab = 0
    @State private var mode = 0
    // 与下方方盘共用选中宫位（同 SceneStorage 键，点圆盘方盘同步）
    @SceneStorage("ziwei.selectedBranch") private var selectedStored: Int = -1

    private var activeBranch: Int {
        (0..<12).contains(selectedStored) ? selectedStored : chart.mingGong
    }
    private var palace: ZiweiPalace { chart.palaces[activeBranch] }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            tabBar
            modeBar
            wheel
            detailCard
            trioCards
            tongsuCard
            bottomButtons
        }
        .padding(14)
        .background(
            LinearGradient(colors: [KanyuV6.Xuan.ziweiDeep,
                                    KanyuV6.Xuan.ziweiViolet.opacity(0.82)],
                           startPoint: .top, endPoint: .bottom)
        )
        .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Xuan.gridCardRadius,
                                    style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: KanyuV6.Xuan.gridCardRadius,
                                  style: .continuous)
            .stroke(KanyuV6.Xuan.ziweiGold.opacity(0.55), lineWidth: 1))
    }

    // MARK: 页签（锚点滚动到对应区块）
    private var tabBar: some View {
        let tabs: [(String, String)] = [
            ("命盘", "ziwei.wheel"),
            ("盘面解析", "ziwei.board"),
            ("流年运势", "ziwei.year"),
            ("三术合参", "ziwei.ai"),
        ]
        return HStack(spacing: 4) {
            ForEach(tabs.indices, id: \.self) { i in
                Button {
                    tab = i
                    onJump(tabs[i].1)
                } label: {
                    Text(tabs[i].0.scriptConverted)
                        .font(.subheadline)
                        .fontWeight(tab == i ? .bold : .regular)
                        .foregroundStyle(tab == i ? KanyuV6.Xuan.ziweiDeep
                                         : KanyuV6.Xuan.ziweiCream)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(tab == i ? KanyuV6.Xuan.ziweiGold : Color.clear)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(tab == i ? [.isSelected] : [])
            }
        }
        .padding(4)
        .background(KanyuV6.Xuan.ziweiDeep.opacity(0.55))
        .clipShape(Capsule())
        .overlay(Capsule().stroke(KanyuV6.Xuan.ziweiGold.opacity(0.6), lineWidth: 1))
    }

    // MARK: 盘式（本命盘/大限/流年/流月：点选定位到对应宫位）
    private func focusBranch(for mode: Int) -> Int {
        let now = Calendar.current.dateComponents([.year, .month], from: Date())
        switch mode {
        case 1: // 大限：虚岁落入哪步大限
            let age = max((now.year ?? chart.birthYear) - chart.birthYear + 1, 1)
            return chart.palaces.first {
                ($0.decadal.first ?? 0) <= age && age <= ($0.decadal.last ?? 0)
            }?.branch ?? chart.mingGong
        case 2: // 流年命宫在年支宫
            let solar = Solar.fromYmdHms(year: now.year ?? 2026, month: 7, day: 1, hour: 12, minute: 0)
            return solar.lunar.yearZhiIndex % 12
        case 3: // 流月命宫（斗君法，现算）
            let solar = Solar.fromYmdHms(year: now.year ?? 2026, month: now.month ?? 1, day: 15, hour: 12, minute: 0)
            return ZiweiCore.monthPalace(chart, year: now.year ?? 2026,
                                         lunarMonth: abs(solar.lunar.month))
        default:
            return chart.mingGong
        }
    }

    private var modeBar: some View {
        let modes = ["本命盘", "大限", "流年", "流月"]
        return HStack(spacing: 4) {
            ForEach(modes.indices, id: \.self) { i in
                Button {
                    mode = i
                    KyV6.impact(.light)
                    withAnimation(KyMotion.toggle) {
                        selectedStored = focusBranch(for: i)
                    }
                } label: {
                    Text(modes[i].scriptConverted)
                        .font(.subheadline)
                        .fontWeight(mode == i ? .bold : .regular)
                        .foregroundStyle(mode == i ? KanyuV6.Xuan.ziweiDeep
                                         : KanyuV6.Xuan.ziweiCream)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .background(mode == i ? KanyuV6.Xuan.ziweiCream : Color.clear)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(modes[i])，定位到\(chart.palaces[focusBranch(for: i)].name)")
                .accessibilityAddTraits(mode == i ? [.isSelected] : [])
            }
        }
        .padding(4)
        .frame(maxWidth: 340)
        .frame(maxWidth: .infinity)
        .background(KanyuV6.Xuan.ziweiDeep.opacity(0.45))
        .clipShape(Capsule())
        .overlay(Capsule().stroke(KanyuV6.Xuan.ziweiGold.opacity(0.45), lineWidth: 0.8))
    }

    // MARK: 十二宫圆盘（命宫在顶，宫名序顺时针；点宫联动详解与方盘）
    private var wheel: some View {
        let names = ["命宫", "兄弟", "夫妻", "子女", "财帛", "疾厄",
                     "迁移", "仆役", "官禄", "田宅", "福德", "父母"]
        return GeometryReader { geo in
            let size = min(geo.size.width, KanyuV6.Xuan.ziweiWheelSize)
            let center = CGPoint(x: geo.size.width / 2, y: size / 2)
            let outer = size / 2
            let inner = outer * 0.52
            ZStack {
                Circle()
                    .stroke(KanyuV6.Xuan.ziweiGold.opacity(0.85), lineWidth: 1.6)
                    .frame(width: size, height: size)
                    .position(center)
                Circle()
                    .stroke(KanyuV6.Xuan.ziweiGold.opacity(0.6), lineWidth: 1)
                    .frame(width: inner * 2, height: inner * 2)
                    .position(center)
                ForEach(0..<12, id: \.self) { i in
                    let branch = (chart.mingGong - i + 12) % 12
                    let p = chart.palaces[branch]
                    let start = -90.0 + Double(i) * 30.0 - 15.0
                    let mid = start + 15.0
                    let labelR = (outer + inner) / 2
                    let lx = center.x + labelR * cos(mid * .pi / 180)
                    let ly = center.y + labelR * sin(mid * .pi / 180)
                    ZiweiSectorShape(startAngle: start, endAngle: start + 30,
                                     innerRatio: 0.52)
                        .fill(branch == activeBranch
                              ? KanyuV6.Xuan.ziweiGold.opacity(0.85)
                              : KanyuV6.Xuan.ziweiCream.opacity(0.08))
                        .overlay(
                            ZiweiSectorShape(startAngle: start, endAngle: start + 30,
                                             innerRatio: 0.52)
                                .stroke(KanyuV6.Xuan.ziweiGold.opacity(
                                    branch == chart.mingGong ? 0.95 : 0.4),
                                        lineWidth: branch == chart.mingGong ? 1.6 : 0.8)
                        )
                        .frame(width: size, height: size)
                        .position(center)
                        .onTapGesture {
                            KyV6.impact(.light)
                            withAnimation(KyMotion.toggle) { selectedStored = branch }
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(names[i])，\(p.stem)\(ZiweiCore.DZ[branch])，主星\(p.majors.isEmpty ? "无，借对宫" : p.majors.map { $0.star }.joined(separator: "、"))")
                        .accessibilityAddTraits(branch == activeBranch ? [.isSelected] : [])
                    VStack(spacing: 1) {
                        Text(names[i].scriptConverted)
                            .font(.system(size: 12, weight: .bold, design: .serif))
                        Text((p.majors.isEmpty ? "借对宫"
                              : p.majors.map { $0.star }.joined(separator: " ")).scriptConverted)
                            .font(.system(size: 10))
                            .lineLimit(2)
                            .multilineTextAlignment(.center)
                    }
                    .foregroundStyle(branch == activeBranch
                                     ? KanyuV6.Xuan.ziweiDeep
                                     : KanyuV6.Xuan.ziweiCream)
                    .frame(width: 64)
                    .position(x: lx, y: ly)
                    .allowsHitTesting(false)
                }
                VStack(spacing: 3) {
                    Image(systemName: "sparkles")
                        .font(.title3)
                        .foregroundStyle(KanyuV6.Xuan.ziweiGold)
                    Text(chart.juName.scriptConverted)
                        .font(.system(.headline, design: .serif)).fontWeight(.bold)
                        .foregroundStyle(KanyuV6.Xuan.ziweiCream)
                    Text("命宫\(chart.palaces[chart.mingGong].stem)\(ZiweiCore.DZ[chart.mingGong]) · 身宫\(chart.palaces[chart.shenGong].name)".scriptConverted)
                        .font(.caption2)
                        .foregroundStyle(KanyuV6.Xuan.ziweiCream.opacity(0.85))
                        .multilineTextAlignment(.center)
                }
                .frame(width: inner * 1.7)
                .position(center)
                .allowsHitTesting(false)
            }
        }
        .frame(height: KanyuV6.Xuan.ziweiWheelSize)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("紫微十二宫圆盘，命宫在顶，点任意宫位看详解")
    }

    // MARK: 选中宫详解（主星/格局/命格/五行/特质，全部实算）
    private var gejuText: String {
        let ming = chart.palaces[chart.mingGong]
        func stars(_ name: String) -> [String] {
            chart.palaces.first { $0.name == name }?.majors.map { $0.star } ?? []
        }
        let sanfang = ming.majors.map { $0.star } + stars("财帛") + stars("官禄")
        var notes: [String] = []
        if palace.majors.contains(where: { $0.star == "紫微" })
            && palace.majors.contains(where: { $0.star == "天府" }) {
            notes.append("紫府同宫")
        }
        if activeBranch == chart.mingGong {
            if sanfang.contains("七杀") && sanfang.contains("破军") && sanfang.contains("贪狼") {
                notes.append("杀破狼格")
            }
            let jiYue = ["天机", "太阴", "天同", "天梁"]
            if sanfang.filter({ jiYue.contains($0) }).count >= 3 {
                notes.append("机月同梁格")
            }
            if ming.majors.contains(where: { $0.star == "紫微" })
                && (ming.majors.contains(where: { $0.star == "天府" })
                    || stars("迁移").contains("天府")) {
                notes.append("紫府朝垣")
            }
            if sanfang.contains("太阳") && sanfang.contains("太阴") {
                notes.append("日月并明")
            }
        }
        if notes.isEmpty {
            let opp = chart.palaces[(activeBranch + 6) % 12]
            return "三方四正合看（对宫\(opp.name)）"
        }
        return notes.joined(separator: " · ")
    }

    private var detailCard: some View {
        let p = palace
        let opp = chart.palaces[(activeBranch + 6) % 12]
        let majorText = p.majors.isEmpty
            ? "无主星 · 借对宫\(opp.name)\(opp.majors.map { $0.star }.joined(separator: "、"))"
            : p.majors.map {
                $0.star + ZiweiBrightness.of($0.star, branch: p.branch)
                    + ($0.mutagen.map { "化\($0)" } ?? "")
            }.joined(separator: "、")
        let firstStar = p.majors.first?.star ?? opp.majors.first?.star
        let nature = firstStar.flatMap { ZiweiReading.starNature[$0] }
        let mingGe = nature.map { String($0.split(separator: "：").first ?? "") }
            ?? "借对宫定型"
        let trait = p.majors.compactMap {
            ZiweiReading.palaceRoles[p.name]?[$0.star]
        }.first ?? nature ?? "主星坐守，合三方四正看"
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("\(p.name)详解".scriptConverted)
                    .font(.system(.title3, design: .serif)).fontWeight(.bold)
                    .foregroundStyle(KanyuV6.Xuan.ziweiCream)
                Text("\(p.stem)\(ZiweiCore.DZ[p.branch]) · 大限 \(p.decadal.first ?? 0)–\(p.decadal.last ?? 0) 岁".scriptConverted)
                    .font(.caption)
                    .foregroundStyle(KanyuV6.Xuan.ziweiCream.opacity(0.8))
                Spacer(minLength: 0)
                if p.isBody {
                    Text("身宫".scriptConverted)
                        .font(.caption2).fontWeight(.bold)
                        .foregroundStyle(KanyuV6.Xuan.ziweiDeep)
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(KanyuV6.Xuan.ziweiGold)
                        .clipShape(Capsule())
                }
            }
            detailRow(icon: "star.fill", label: "主星", value: majorText)
            detailRow(icon: "person.3.fill", label: "格局", value: gejuText)
            detailRow(icon: "scalemass.fill", label: "命格", value: mingGe)
            detailRow(icon: "flame.fill", label: "五行",
                      value: "\(chart.juName)（命宫\(chart.palaces[chart.mingGong].stem)\(ZiweiCore.DZ[chart.mingGong])纳音定局）")
            detailRow(icon: "person.fill", label: "特质", value: trait)
        }
        .padding(14)
        .background(KanyuV6.Xuan.ziweiCream.opacity(0.10))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .stroke(KanyuV6.Xuan.ziweiGold.opacity(0.5), lineWidth: 0.9))
    }

    private func detailRow(icon: String, label: String, value: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.subheadline)
                .foregroundStyle(KanyuV6.Xuan.ziweiGold)
                .frame(width: 22)
            Text(label.scriptConverted)
                .font(.subheadline).fontWeight(.semibold)
                .foregroundStyle(KanyuV6.Xuan.ziweiCream.opacity(0.85))
                .frame(width: 44, alignment: .leading)
            Text(value.scriptConverted)
                .font(.subheadline)
                .foregroundStyle(KanyuV6.Xuan.ziweiCream)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label)：\(value)")
    }

    // MARK: 三卡（盘面总览/星曜分析/格局论断，锚点跳转）
    private var trioCards: some View {
        let cards: [(String, String, String, String)] = [
            ("盘面总览", "十二宫星曜 · 一目了然", "globe.asia.australia.fill", "ziwei.board"),
            ("星曜分析", "主星辅星 · 性情格局", "sparkles", "ziwei.reading"),
            ("格局论断", "成格破格 · 吉凶层次", "scroll.fill", "ziwei.reading"),
        ]
        return HStack(spacing: 10) {
            ForEach(cards.indices, id: \.self) { i in
                Button { onJump(cards[i].3) } label: {
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            Text(cards[i].0.scriptConverted)
                                .font(.system(.headline, design: .serif)).fontWeight(.bold)
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.right").font(.caption2)
                        }
                        Text(cards[i].1.scriptConverted)
                            .font(.caption2)
                            .fixedSize(horizontal: false, vertical: true)
                        Image(systemName: cards[i].2)
                            .font(.title2)
                            .foregroundStyle(KanyuV6.Xuan.ziweiGold)
                            .padding(.top, 4)
                    }
                    .foregroundStyle(KanyuV6.Xuan.ziweiCream)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(KanyuV6.Xuan.ziweiCream.opacity(0.10))
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(KanyuV6.Xuan.ziweiGold.opacity(0.5), lineWidth: 0.9))
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: 通俗解读（命宫定型卡原文，实算）
    private var tongsuCard: some View {
        let first = ZiweiReading.cards(chart: chart).first
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("通俗解读".scriptConverted)
                    .font(.system(.title3, design: .serif)).fontWeight(.bold)
                    .foregroundStyle(KanyuV6.Xuan.ziweiGold)
                Spacer(minLength: 0)
                Button { onJump("ziwei.reading") } label: {
                    Image(systemName: "chevron.right")
                        .font(.caption).fontWeight(.semibold)
                        .foregroundStyle(KanyuV6.Xuan.ziweiCream)
                        .frame(width: 28, height: 28)
                        .overlay(Circle().stroke(KanyuV6.Xuan.ziweiGold.opacity(0.7), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("看完整解读")
            }
            if let first {
                Text(first.conclusion.scriptConverted)
                    .font(.callout)
                    .foregroundStyle(KanyuV6.Xuan.ziweiCream)
                    .fixedSize(horizontal: false, vertical: true)
                Text("依据：\(first.facts)".scriptConverted)
                    .font(.caption2)
                    .foregroundStyle(KanyuV6.Xuan.ziweiCream.opacity(0.75))
            }
        }
        .padding(14)
        .background(KanyuV6.Xuan.ziweiCream.opacity(0.10))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .stroke(KanyuV6.Xuan.ziweiGold.opacity(0.5), lineWidth: 0.9))
    }

    // MARK: 底部三按钮（AI 解读/生成报告/星曜百科）
    private var bottomButtons: some View {
        HStack(spacing: 10) {
            Button { onJump("ziwei.ai") } label: {
                Label("AI 智能解读".scriptConverted, systemImage: "sparkles")
                    .font(.subheadline).fontWeight(.bold)
                    .foregroundStyle(KanyuV6.Xuan.ziweiDeep)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(KanyuV6.Xuan.ziweiGold)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            NavigationLink { ZiweiPosterSheetView(chart: chart, name: name) } label: {
                Label("生成报告".scriptConverted, systemImage: "doc.text.fill")
                    .font(.subheadline).fontWeight(.semibold)
                    .foregroundStyle(KanyuV6.Xuan.ziweiCream)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(KanyuV6.Xuan.ziweiCream.opacity(0.14))
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(KanyuV6.Xuan.ziweiGold.opacity(0.6), lineWidth: 0.9))
            }
            .buttonStyle(.plain)
            NavigationLink { ClassicsView() } label: {
                Label("星曜百科".scriptConverted, systemImage: "book.fill")
                    .font(.subheadline).fontWeight(.semibold)
                    .foregroundStyle(KanyuV6.Xuan.ziweiCream)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(KanyuV6.Xuan.ziweiCream.opacity(0.14))
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(KanyuV6.Xuan.ziweiGold.opacity(0.6), lineWidth: 0.9))
            }
            .buttonStyle(.plain)
        }
    }
}

// MARK: - 圆盘扇区形状（角度制，0° 朝右、顺时针为正，与 SwiftUI 坐标一致）
struct ZiweiSectorShape: Shape {
    var startAngle: Double
    var endAngle: Double
    var innerRatio: CGFloat

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outer = min(rect.width, rect.height) / 2
        let inner = outer * innerRatio
        var path = Path()
        path.addArc(center: center, radius: outer,
                    startAngle: .degrees(startAngle),
                    endAngle: .degrees(endAngle), clockwise: false)
        path.addArc(center: center, radius: inner,
                    startAngle: .degrees(endAngle),
                    endAngle: .degrees(startAngle), clockwise: true)
        path.closeSubpath()
        return path
    }
}
