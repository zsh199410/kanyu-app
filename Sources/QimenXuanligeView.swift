// 玄理阁五图 UI 第四批 · 奇门页（Build 672）
// 参考图 goals/app/hidden_files/ui-reference-20261217/04-qimen.jpg。
// 恒棕：棕金头图（金龙红日）+ 卷轴概览。只换视觉与信息排布：
// 数据全部取现有 QimenEngine.Chart，不改定局口径。
// 参考图示例有硬伤（「有门」错字、壬午时与辛卯时矛盾、人物
// 与他页不一致），一律不抄，盘面以引擎现算为准；无假分数，
// 多维解读只给定性（吉/平/慎）+ 落宫依据。
import SwiftUI
import UIKit

// MARK: - 头图标题区（棕金素材，缺失渐变兜底）+ 分享/更多
struct QimenXuanHeader: View {
    let chart: QimenEngine.Chart?
    let name: String

    private var shareText: String {
        guard let ch = chart else { return "奇门遁甲 · 三术合参" }
        return "奇门遁甲\(name.isEmpty ? "" : " · \(name)")：\(ch.yang ? "阳遁" : "阴遁")\(ch.ju)局，值符天\(ch.zhiFuStar)星，值使\(ch.zhiShiDoor)门，\(ch.xunShou)旬，空亡\(ch.kongWang)，驿马\(ch.maXing)。四柱 \(ch.pillars.joined(separator: " "))"
    }

    var body: some View {
        ZStack(alignment: .leading) {
            if let ui = HomeXuanligeView.bundledImage("xuan-qimen-hero") {
                Image(uiImage: ui)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity,
                           minHeight: KanyuV6.Xuan.qimenHeroHeight,
                           maxHeight: KanyuV6.Xuan.qimenHeroHeight)
                    .clipped()
                    .accessibilityHidden(true)
            } else {
                LinearGradient(colors: [KanyuV6.Xuan.qimenDeep,
                                        KanyuV6.Xuan.qimenBrown],
                               startPoint: .topLeading,
                               endPoint: .bottomTrailing)
                    .accessibilityHidden(true)
            }
            LinearGradient(colors: [KanyuV6.Xuan.qimenDeep.opacity(0.72),
                                    KanyuV6.Xuan.qimenDeep.opacity(0)],
                           startPoint: .leading, endPoint: .trailing)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 10) {
                    ZStack {
                        Circle().fill(KanyuV6.Xuan.qimenDeep.opacity(0.85))
                        Image(systemName: "yinyang")
                            .font(.title3)
                            .foregroundStyle(KanyuV6.Xuan.qimenGold)
                    }
                    .frame(width: 52, height: 52)
                    .overlay(Circle().stroke(KanyuV6.Xuan.qimenGold, lineWidth: 1.5))
                    VStack(alignment: .leading, spacing: 3) {
                        Text("奇门遁甲".scriptConverted)
                            .font(.system(.largeTitle, design: .serif))
                            .fontWeight(.bold)
                            .foregroundStyle(KanyuV6.Xuan.qimenCream)
                        Text("运筹 · 决策 · 趋吉避凶".scriptConverted)
                            .font(.subheadline)
                            .foregroundStyle(KanyuV6.Xuan.qimenCream.opacity(0.85))
                    }
                    Spacer(minLength: 0)
                    VStack(spacing: 8) {
                        ShareLink(item: shareText) {
                            headerRoundButton(icon: "square.and.arrow.up", label: "分享")
                        }
                        .accessibilityLabel("分享奇门盘摘要")
                        Menu {
                            NavigationLink { QimenCasesView() } label: {
                                Label("奇门案例库".scriptConverted, systemImage: "books.vertical")
                            }
                            NavigationLink { ClassicsView() } label: {
                                Label("古籍检索".scriptConverted, systemImage: "book")
                            }
                        } label: {
                            headerRoundButton(icon: "ellipsis", label: "更多")
                        }
                        .accessibilityLabel("更多")
                    }
                }
                if let ch = chart {
                    Text("\(ch.yang ? "阳遁" : "阴遁")\(ch.ju)局 · 值符天\(ch.zhiFuStar) · 值使\(ch.zhiShiDoor)门 · \(ch.pillars.last ?? "")时".scriptConverted)
                        .font(.caption).fontWeight(.semibold)
                        .foregroundStyle(KanyuV6.Xuan.qimenCream)
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(KanyuV6.Xuan.qimenDeep.opacity(0.65))
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(KanyuV6.Xuan.qimenGold.opacity(0.7), lineWidth: 0.8))
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
        }
        .frame(height: KanyuV6.Xuan.qimenHeroHeight)
        .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Xuan.gridCardRadius,
                                    style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: KanyuV6.Xuan.gridCardRadius,
                                  style: .continuous)
            .stroke(KanyuV6.Xuan.qimenGold.opacity(0.55), lineWidth: 1))
    }

    private func headerRoundButton(icon: String, label: String) -> some View {
        VStack(spacing: 1) {
            Image(systemName: icon).font(.caption).fontWeight(.semibold)
            Text(label.scriptConverted).font(.caption2)
        }
        .foregroundStyle(KanyuV6.Xuan.qimenCream)
        .frame(width: 46, height: 46)
        .background(KanyuV6.Xuan.qimenDeep.opacity(0.55))
        .clipShape(Circle())
        .overlay(Circle().stroke(KanyuV6.Xuan.qimenGold.opacity(0.75), lineWidth: 1))
    }
}

// MARK: - 页签 + 九宫盘 + 本局概览 + 多维解读 + 实战工作台 + 三按钮
struct QimenXuanOverview: View {
    let chart: QimenEngine.Chart
    var onJump: (String) -> Void
    var onSelectPalace: (Int) -> Void
    @State private var tab = 0
    // 与下方九宫盘共用选中宫位（同 SceneStorage 键，点选同步）
    @SceneStorage("qimen.selectedPalace") private var selectedStored: Int = -1

    private var tabs: [(String, String)] {
        [("排盘", "qimen.board"), ("格局分析", "qimen.pattern"),
         ("用神分析", "qimen.yongshen"), ("实战应用", "qimen.work")]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            tabBar
            nineGrid.id("qimen.grid")
            overviewCard
            multiCard.id("qimen.multi")
            workbench.id("qimen.work")
            bottomButtons
        }
        .padding(14)
        .background(KanyuV6.Xuan.qimenDeep)
        .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Xuan.gridCardRadius,
                                    style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: KanyuV6.Xuan.gridCardRadius,
                                  style: .continuous)
            .stroke(KanyuV6.Xuan.qimenGold.opacity(0.45), lineWidth: 0.8))
    }

    // MARK: 页签（金胶囊，锚点滚动到原有区块）
    private var tabBar: some View {
        HStack(spacing: 8) {
            ForEach(tabs.indices, id: \.self) { i in
                Button {
                    tab = i
                    onJump(tabs[i].1)
                } label: {
                    Text(tabs[i].0.scriptConverted)
                        .font(.subheadline).fontWeight(tab == i ? .bold : .medium)
                        .foregroundStyle(tab == i ? KanyuV6.Xuan.qimenDeep
                                                  : KanyuV6.Xuan.qimenCream)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(tab == i ? KanyuV6.Xuan.qimenGold
                                             : KanyuV6.Xuan.qimenBrown.opacity(0.55),
                                    in: Capsule())
                        .overlay(Capsule().stroke(
                            KanyuV6.Xuan.qimenGold.opacity(0.6), lineWidth: 0.7))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(tab == i ? .isSelected : [])
            }
        }
    }

    // MARK: 九宫盘（后天八卦方位，值符金框/值使朱框，点宫联动详情）
    private var nineGrid: some View {
        VStack(spacing: 8) {
            ForEach([[4, 9, 2], [3, 5, 7], [8, 1, 6]], id: \.self) { row in
                HStack(spacing: 8) {
                    ForEach(row, id: \.self) { p in
                        Button { onSelectPalace(p) } label: { gridCell(p) }
                            .buttonStyle(.plain)
                    }
                }
            }
            Text("金框值符星宫 · 朱框值使门宫 · 点宫看详情".scriptConverted)
                .font(.caption2)
                .foregroundStyle(KanyuV6.Xuan.qimenCream.opacity(0.75))
        }
    }

    private func gridCell(_ p: Int) -> some View {
        let pc = chart.palaces[p]
        let isFu = chart.zhiFuPalace == p
        let isShi = chart.zhiShiPalace == p
        let isSel = selectedStored == p
        let name = QimenEngine.palaceName[p] ?? ""
        let dir = QimenEngine.palaceDir[p] ?? ""
        return VStack(spacing: 2) {
            Text("\(name)\(p)宫 · \(dir)".scriptConverted)
                .font(.caption2).fontWeight(.semibold)
                .foregroundStyle(KanyuV6.Xuan.qimenBrown)
            if p == 5 {
                Image(systemName: "yinyang")
                    .font(.title2)
                    .foregroundStyle(KanyuV6.Xuan.qimenBrown)
                    .accessibilityHidden(true)
                Text("中宫 · 地盘\(pc?.diStem ?? "—")".scriptConverted)
                    .font(.caption).foregroundStyle(Ky.ink)
            } else {
                Text(pc?.star.map { "天\($0)星" } ?? "—")
                    .font(.callout).fontWeight(.bold).foregroundStyle(Ky.ink)
                Text(pc?.door.map { "\($0)门" } ?? "—")
                    .font(.callout)
                    .foregroundStyle(isShi ? Ky.cinnabar : Ky.ink)
                Text("\(pc?.tianStem ?? "—") / \(pc?.diStem ?? "—") · \(pc?.god ?? "—")")
                    .font(.caption2).foregroundStyle(Ky.sub)
            }
            if isFu || isShi {
                Text((isFu && isShi ? "值符 · 值使" : isFu ? "值符" : "值使").scriptConverted)
                    .font(.caption2).fontWeight(.bold)
                    .foregroundStyle(isFu ? KanyuV6.Xuan.qimenBrown : Ky.cinnabar)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10).padding(.horizontal, 4)
        .background(KanyuV6.Xuan.creamCard)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
            .stroke(isFu ? KanyuV6.Xuan.qimenGold
                         : isShi ? Ky.cinnabar
                                 : KanyuV6.Xuan.qimenGold.opacity(isSel ? 0.9 : 0.35),
                    lineWidth: isFu || isShi || isSel ? 1.6 : 0.7))
        .accessibilityLabel("\(name)\(p)宫\(dir)：\(pc?.star.map { "天\($0)星" } ?? "无星")，\(pc?.door.map { "\($0)门" } ?? "无门")\(isFu ? "，值符" : "")\(isShi ? "，值使" : "")")
    }

    // MARK: 本局概览（卷轴卡，全部实算）
    private func palaceText(_ p: Int) -> String {
        "\(QimenEngine.palaceName[p] ?? "")\(p)宫（\(QimenEngine.palaceDir[p] ?? "")）"
    }
    private func branchPalaceText(_ branches: String) -> String {
        let pals = branches.compactMap { QimenEngine.branchPalace[String($0)] }
        let uniq = Array(NSOrderedSet(array: pals)) as? [Int] ?? pals
        return uniq.map { palaceText($0) }.joined(separator: "、")
    }

    private var overviewCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "scroll").foregroundStyle(KanyuV6.Xuan.qimenBrown)
                Text("本局概览".scriptConverted)
                    .font(.system(.title3, design: .serif)).fontWeight(.bold)
                    .foregroundStyle(Ky.ink)
                Spacer(minLength: 0)
                Text("\(chart.jieqi) · \(chart.sanyuan)".scriptConverted)
                    .font(.caption).foregroundStyle(Ky.sub)
            }
            overviewRow("局式", "\(chart.yang ? "阳遁" : "阴遁")\(chart.ju)局 · \(chart.dingju) · 寄宫\(chart.jigong.name)")
            overviewRow("值符", "天\(chart.zhiFuStar)星（临\(palaceText(chart.zhiFuPalace))）")
            overviewRow("值使", "\(chart.zhiShiDoor)门（临\(palaceText(chart.zhiShiPalace))）")
            overviewRow("旬首", "\(chart.xunShou)旬")
            overviewRow("空亡", "\(chart.kongWang)（\(branchPalaceText(chart.kongWang))）")
            overviewRow("驿马", "\(chart.maXing)（\(branchPalaceText(chart.maXing))）")
            overviewRow("时空", "四柱 \(chart.pillars.joined(separator: " ")) · \(chart.lunarText)")
            overviewRow("格局", chart.hitPatterns.isEmpty
                ? "本局无 v1 格局命中，盘面平顺"
                : chart.hitPatterns.map { "\($0.pattern.name)（\(QimenEngine.palaceName[$0.palace] ?? "")宫）" }
                    .joined(separator: "、"))
        }
        .padding(14)
        .background(KanyuV6.Xuan.riceGold)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
            .stroke(KanyuV6.Xuan.qimenGold.opacity(0.7), lineWidth: 1))
    }

    private func overviewRow(_ label: String, _ value: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(label.scriptConverted)
                .font(.caption).fontWeight(.bold)
                .foregroundStyle(KanyuV6.Xuan.qimenCream)
                .frame(width: 44)
                .padding(.vertical, 3)
                .background(KanyuV6.Xuan.qimenBrown, in: Capsule())
            Text(value.scriptConverted)
                .font(.callout).foregroundStyle(Ky.ink)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    // MARK: 多维解读（用神落宫实算，定性吉/平/慎，无假分）
    private func doorPalace(_ door: String) -> Int? {
        chart.palaces.first { $0.value.door == door }?.key
    }
    private func starPalace(_ star: String) -> Int? {
        chart.palaces.first { $0.value.star == star }?.key
    }
    private func godPalace(_ god: String) -> Int? {
        chart.palaces.first { $0.value.god == god }?.key
    }
    /// 定性：落宫格局吉多于凶且无四害为「吉」，凶格或四害为「慎」，余「平」
    private func verdict(_ p: Int?) -> (String, Color) {
        guard let p, let pc = chart.palaces[p] else { return ("平", Ky.sub) }
        let good = pc.patterns.filter { $0.good }.count
        let bad = pc.patterns.filter { !$0.good }.count
        let harm = pc.siHaiKong || pc.siHaiJiXing || pc.siHaiRuMu || pc.siHaiMenPo
        if bad > good || harm { return ("慎", Ky.cinnabar) }
        if good > bad { return ("吉", Ky.jade) }
        return ("平", Ky.sub)
    }
    private func palaceNote(_ p: Int?) -> String {
        guard let p, let pc = chart.palaces[p] else { return "落宫未明" }
        var parts = ["落\(palaceText(p))"]
        if chart.zhiFuPalace == p { parts.append("值符同宫") }
        if chart.zhiShiPalace == p { parts.append("值使同宫") }
        if !pc.patterns.isEmpty {
            parts.append("格局" + pc.patterns.map { $0.name }.joined(separator: "、"))
        }
        var harms: [String] = []
        if pc.siHaiKong { harms.append("空") }
        if pc.siHaiJiXing { harms.append("击刑") }
        if pc.siHaiRuMu { harms.append("入墓") }
        if pc.siHaiMenPo { harms.append("门迫") }
        if !harms.isEmpty { parts.append("四害" + harms.joined(separator: "、")) }
        return parts.joined(separator: " · ")
    }

    private var multiCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("多维解读".scriptConverted)
                .font(.system(.title3, design: .serif)).fontWeight(.bold)
                .foregroundStyle(KanyuV6.Xuan.qimenCream)
            multiRow("事业", "briefcase", "开门 · 值符", doorPalace("开"))
            multiRow("财运", "banknote", "生门", doorPalace("生"))
            multiRow("感情", "heart", "六合", godPalace("六合"))
            multiRow("健康", "cross.case", "天芮星 · 死门", starPalace("芮"))
            multiRow("出行", "paperplane", "值使\(chart.zhiShiDoor)门 · 驿马\(chart.maXing)",
                     chart.zhiShiPalace)
            Text("定性按用神落宫格局与四害现算，只作趋避参考，不作最终决定。".scriptConverted)
                .font(.caption2)
                .foregroundStyle(KanyuV6.Xuan.qimenCream.opacity(0.7))
        }
    }

    private func multiRow(_ title: String, _ icon: String,
                          _ yong: String, _ p: Int?) -> some View {
        let (word, color) = verdict(p)
        return HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(KanyuV6.Xuan.qimenBrown)
                .frame(width: 26, height: 26)
                .background(KanyuV6.Xuan.riceGold, in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) {
                    Text(title.scriptConverted)
                        .font(.headline).foregroundStyle(Ky.ink)
                    Text("用神 \(yong)".scriptConverted)
                        .font(.caption).foregroundStyle(Ky.sub)
                    Spacer(minLength: 0)
                    Text(word.scriptConverted)
                        .font(.caption).fontWeight(.bold)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10).padding(.vertical, 3)
                        .background(color, in: Capsule())
                }
                Text(palaceNote(p).scriptConverted)
                    .font(.callout).foregroundStyle(Ky.sub)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(12)
        .background(KanyuV6.Xuan.creamCard)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
            .stroke(KanyuV6.Xuan.qimenGold.opacity(0.4), lineWidth: 0.7))
    }

    // MARK: 实战工作台三卡（接现有工具页）
    private var workbench: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("实战工作台".scriptConverted)
                .font(.system(.title3, design: .serif)).fontWeight(.bold)
                .foregroundStyle(KanyuV6.Xuan.qimenCream)
            HStack(spacing: 10) {
                workCard("zeji", icon: "calendar.badge.checkmark",
                         title: "择吉应期", sub: "选时择日")
                workCard("lucky", icon: "location.north.line",
                         title: "方位布局", sub: "趋吉避凶")
                workCard("interpret", icon: "briefcase",
                         title: "谋事策略", sub: "事业决策")
            }
        }
    }

    @ViewBuilder
    private func workCard(_ id: String, icon: String,
                          title: String, sub: String) -> some View {
        if let item = AllToolsData.item(for: id) {
            NavigationLink { ContextualToolDestination(item: item) } label: {
                VStack(spacing: 6) {
                    Image(systemName: icon)
                        .font(.title3)
                        .foregroundStyle(KanyuV6.Xuan.qimenBrown)
                    Text(title.scriptConverted)
                        .font(.subheadline).fontWeight(.bold)
                        .foregroundStyle(Ky.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(sub.scriptConverted)
                        .font(.caption2).foregroundStyle(Ky.sub)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14).padding(.horizontal, 6)
                .background(KanyuV6.Xuan.creamCard)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(KanyuV6.Xuan.qimenGold.opacity(0.45), lineWidth: 0.7))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: 底部三按钮
    private var bottomButtons: some View {
        HStack(spacing: 10) {
            Button { onJump("qimen.ai") } label: {
                bottomLabel(icon: "sparkles", title: "AI 智能解读",
                            fill: KanyuV6.Xuan.pineDeep, fg: .white)
            }
            .buttonStyle(.plain)
            if let item = AllToolsData.item(for: "poster") {
                NavigationLink { ContextualToolDestination(item: item) } label: {
                    bottomLabel(icon: "photo.artframe", title: "生成报告",
                                fill: KanyuV6.Xuan.riceGold, fg: Ky.ink)
                }
                .buttonStyle(.plain)
            }
            NavigationLink { QimenCasesView() } label: {
                bottomLabel(icon: "books.vertical", title: "奇门案例",
                            fill: KanyuV6.Xuan.riceGold, fg: Ky.ink)
            }
            .buttonStyle(.plain)
        }
    }

    private func bottomLabel(icon: String, title: String,
                             fill: Color, fg: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon).font(.headline)
            Text(title.scriptConverted)
                .font(.subheadline).fontWeight(.bold)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(fg)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(fill)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
            .stroke(KanyuV6.Xuan.qimenGold.opacity(0.6), lineWidth: 0.8))
        .contentShape(Rectangle())
    }
}
