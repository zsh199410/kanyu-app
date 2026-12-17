// 玄理阁五图 UI 第一批 · 首页（Build 669，2026-12-17 机主点选）
// 参考图 goals/app/hidden_files/ui-reference-20261217/01-home.jpg。
// App 名保留「三术合参」，副题「八字 · 紫微 · 奇门 · 堪舆」。
// 只换视觉与入口排布：数据取 PeopleStore.currentPerson，
// 目标页全部接现有视图/Tab，不改排盘口径与功能逻辑。
// 旧首页 HomePageView 保留，底部「全部工具」可达其专项入口。
import SwiftUI
import UIKit

struct HomeXuanligeView: View {
    @Binding var selectedTab: Int
    @EnvironmentObject var peopleStore: PeopleStore
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.colorScheme) private var scheme
    @State private var showingPersonPicker = false
    @State private var showingPersonDetail = false
    @State private var showingNewPerson = false
    @State private var showingMyView = false

    init(selectedTab: Binding<Int> = .constant(0)) {
        self._selectedTab = selectedTab
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading,
                       spacing: KanyuV6.Xuan.homeSectionGap) {
                heroHeader.kyStagger(0)
                personCard.kyStagger(1)
                quadGrid.kyStagger(2)
                trioRow.kyStagger(3)
                toolsSection.kyStagger(4)
                allToolsLink.kyStagger(5)
                quickLinks.kyStagger(6)
            }
            .padding(.horizontal, KanyuV6.Metric.pageInset)
            .padding(.bottom, 100)
        }
        .background(Ky.bg)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Ky.bg, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .sheet(isPresented: $showingPersonPicker) { personPickerSheet }
        .sheet(isPresented: $showingNewPerson) {
            PersonFormView(store: peopleStore,
                           person: Person(name: "",
                                          birthEpoch: Date().timeIntervalSince1970),
                           onSaved: { showingNewPerson = false })
        }
        .sheet(isPresented: $showingPersonDetail) {
            if let p = peopleStore.currentPerson {
                NavigationStack {
                    PersonDetailView(person: p, store: peopleStore)
                }
            }
        }
        .navigationDestination(isPresented: $showingMyView) { MyView() }
    }

    // MARK: 头图区：山水素材 + 标题（素材缺失时渐变兜底）
    private var heroHeader: some View {
        ZStack(alignment: .leading) {
            heroImage
            LinearGradient(colors: [Ky.bg.opacity(0.85), Ky.bg.opacity(0)],
                           startPoint: .leading, endPoint: .trailing)
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 10) {
                    taijiBadge(size: 52)
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 8) {
                            Text("三术合参".scriptConverted)
                                .font(.system(.largeTitle, design: .serif))
                                .fontWeight(.bold)
                                .foregroundStyle(Ky.ink)
                            sealTag("国学")
                        }
                        Text("八字 · 紫微 · 奇门 · 堪舆".scriptConverted)
                            .font(.subheadline)
                            .foregroundStyle(KanyuV6.Xuan.pine)
                    }
                }
            }
            .padding(.leading, 4)
        }
        .frame(height: KanyuV6.Xuan.heroHeight)
        .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Xuan.gridCardRadius,
                                    style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("三术合参，八字紫微奇门堪舆")
        .accessibilityIdentifier("workspace.workbench")
    }

    @ViewBuilder private var heroImage: some View {
        if let ui = Self.bundledImage("xuan-home-hero") {
            Image(uiImage: ui)
                .resizable()
                .scaledToFill()
                .frame(maxWidth: .infinity,
                       minHeight: KanyuV6.Xuan.heroHeight,
                       maxHeight: KanyuV6.Xuan.heroHeight)
                .clipped()
                .accessibilityHidden(true)
        } else {
            LinearGradient(colors: [KanyuV6.Xuan.riceGold,
                                    KanyuV6.Xuan.pine.opacity(0.35)],
                           startPoint: .topLeading,
                           endPoint: .bottomTrailing)
                .accessibilityHidden(true)
        }
    }

    static func bundledImage(_ name: String) -> UIImage? {
        if let path = Bundle.main.path(forResource: name, ofType: "jpg") {
            return UIImage(contentsOfFile: path)
        }
        return UIImage(named: name)
    }

    // MARK: 命主卡
    @ViewBuilder private var personCard: some View {
        if let p = peopleStore.currentPerson {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 14) {
                    ZStack {
                        Circle().fill(KanyuV6.Xuan.pineDeep)
                        Image(systemName: "bird.fill")
                            .font(.title2)
                            .foregroundStyle(.white)
                    }
                    .frame(width: 64, height: 64)
                    .overlay(Circle().strokeBorder(KanyuV6.Xuan.goldLine,
                                                   lineWidth: 1.5))
                    .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 8) {
                            Text(p.name.isEmpty ? "未命名" : p.name)
                                .font(.system(.title2, design: .serif))
                                .fontWeight(.bold)
                                .foregroundStyle(Ky.ink)
                            Text("命主".scriptConverted)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 8).padding(.vertical, 3)
                                .background(KanyuV6.Xuan.pine, in: Capsule())
                        }
                        Text(personSubtitle(p))
                            .font(.subheadline)
                            .foregroundStyle(Ky.sub)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                HStack(spacing: 12) {
                    Button { showingPersonPicker = true } label: {
                        Label("切换命主".scriptConverted,
                              systemImage: "arrow.left.arrow.right")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(KanyuV6SecondaryButton())
                    Button { showingPersonDetail = true } label: {
                        Label("查看详情".scriptConverted,
                              systemImage: "doc.text.magnifyingglass")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(KanyuV6SecondaryButton())
                }
            }
            .padding(KanyuV6.Metric.cardInset)
            .background(cardPaper)
            .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Xuan.gridCardRadius,
                                        style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: KanyuV6.Xuan.gridCardRadius,
                                      style: .continuous)
                .strokeBorder(KanyuV6.Xuan.goldLine.opacity(0.55),
                              lineWidth: 0.8))
        } else {
            Button { showingNewPerson = true } label: {
                HStack(spacing: 12) {
                    Image(systemName: "person.crop.circle.badge.plus")
                        .font(.title2).foregroundStyle(KanyuV6.Xuan.pine)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("添加第一位命主档案".scriptConverted)
                            .font(.headline).foregroundStyle(Ky.ink)
                        Text("建档一次，八字、紫微、奇门、堪舆通用".scriptConverted)
                            .font(.caption).foregroundStyle(Ky.sub)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .foregroundStyle(Ky.sub)
                }
                .padding(KanyuV6.Metric.cardInset)
                .background(cardPaper)
                .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Xuan.gridCardRadius,
                                            style: .continuous))
            }
            .buttonStyle(KyPressButtonStyle())
        }
    }

    private func personSubtitle(_ p: Person) -> String {
        let chart = BaziEngine.cachedPaipan(
            clock: p.birthDate, gender: p.gender,
            longitude: p.useLongitude ? p.longitude : nil)
        let sex = p.gender == "M" ? "男" : "女"
        return sex + " · " + chart.pillars.joined(separator: " ")
    }

    @ViewBuilder private var cardPaper: some View {
        if let ui = Self.bundledImage("xuan-card-paper") {
            ZStack {
                KanyuV6.Xuan.creamCard
                Image(uiImage: ui).resizable().scaledToFill()
                    .opacity(scheme == .dark ? 0.16 : 0.55)
            }
            .accessibilityHidden(true)
        } else {
            KanyuV6.Xuan.creamCard
        }
    }

    // MARK: 四宫格 + 中央太极徽章
    private var quadGrid: some View {
        ZStack {
            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    Button { selectedTab = 1 } label: {
                        quadCard(seal: "排盘", title: "核心排盘",
                                 sub: "八字 · 紫微 · 奇门")
                    }.buttonStyle(KyPressButtonStyle())
                    NavigationLink { personDetailOrPeople } label: {
                        quadCard(seal: "命盘", title: "命盘总览",
                                 sub: "四柱格局 · 星曜分布")
                    }.buttonStyle(KyPressButtonStyle())
                }
                HStack(spacing: 12) {
                    toolLink("yearly") {
                        quadCard(seal: "运势", title: "运势分析",
                                 sub: "大运流年 · 吉凶趋避")
                    }
                    toolLink("interpret") {
                        quadCard(seal: "解读", title: "命理解读",
                                 sub: "性格特质 · 发展建议")
                    }
                }
            }
            if !typeSize.isAccessibilitySize {
                taijiBadge(size: KanyuV6.Xuan.medallionSize)
                    .shadow(color: KanyuV6.Xuan.goldLine.opacity(0.5),
                            radius: 10, y: 2)
                    .accessibilityHidden(true)
            }
        }
    }

    @ViewBuilder private var personDetailOrPeople: some View {
        if let p = peopleStore.currentPerson {
            PersonDetailView(person: p, store: peopleStore)
        } else {
            PeopleView()
        }
    }

    private func quadCard(seal: String, title: String,
                          sub: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            sealTag(seal)
            VStack(alignment: .leading, spacing: 4) {
                Text(title.scriptConverted)
                    .font(.system(.title3, design: .serif))
                    .fontWeight(.bold)
                    .foregroundStyle(Ky.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text(sub.scriptConverted)
                    .font(.caption)
                    .foregroundStyle(Ky.sub)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(KanyuV6.Xuan.goldLine)
                .frame(width: 28, height: 28)
                .background(Ky.card, in: Circle())
                .overlay(Circle().strokeBorder(
                    KanyuV6.Xuan.goldLine.opacity(0.6), lineWidth: 0.7))
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 104, alignment: .topLeading)
        .background(cardPaper)
        .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Xuan.gridCardRadius,
                                    style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: KanyuV6.Xuan.gridCardRadius,
                                  style: .continuous)
            .strokeBorder(KanyuV6.Xuan.goldLine.opacity(0.55),
                          lineWidth: 0.8))
        .contentShape(Rectangle())
    }

    // MARK: 三色卡
    private var trioRow: some View {
        HStack(spacing: 12) {
            toolLink("chartdepth") {
                trioCard(title: "综合", sub: "全局分析 · 重点提示",
                         fill: KanyuV6.Xuan.pineDeep, dark: true)
            }
            toolLink("lucky") {
                trioCard(title: "身心补", sub: "五行调和 · 滋养身心",
                         fill: KanyuV6.Xuan.riceGold, dark: false)
            }
            toolLink("poster") {
                trioCard(title: "专属图", sub: "命理图谱 · 一图看懂",
                         fill: KanyuV6.Xuan.sealRed, dark: true)
            }
        }
    }

    private func trioCard(title: String, sub: String,
                          fill: Color, dark: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title.scriptConverted)
                    .font(.system(.title3, design: .serif))
                    .fontWeight(.bold)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.caption2.weight(.semibold))
            }
            Text(sub.scriptConverted)
                .font(.caption2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 8).padding(.vertical, 3)
                .overlay(Capsule().strokeBorder(
                    (dark ? Color.white : Ky.ink).opacity(0.45),
                    lineWidth: 0.7))
            Spacer(minLength: 0)
        }
        .foregroundStyle(dark ? Color.white : Ky.ink)
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 132, alignment: .topLeading)
        .background(fill)
        .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Xuan.gridCardRadius,
                                    style: .continuous))
        .contentShape(Rectangle())
    }

    // MARK: 常用工具
    private var toolsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "cloud.fill")
                    .foregroundStyle(KanyuV6.Xuan.goldLine)
                    .accessibilityHidden(true)
                Text("常用工具".scriptConverted)
                    .font(.system(.title3, design: .serif))
                    .fontWeight(.bold)
                    .foregroundStyle(KanyuV6.Xuan.pine)
                    .accessibilityAddTraits(.isHeader)
                Rectangle().fill(KanyuV6.Xuan.goldLine.opacity(0.5))
                    .frame(height: 0.8)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    toolTile("monthcal", icon: "calendar", label: "日历")
                    toolTile("synastry", icon: "heart.circle", label: "合盘")
                    toolTile("yearly", icon: "chart.line.uptrend.xyaxis",
                             label: "流年")
                    NavigationLink { AllToolsView(selectedTab: $selectedTab) } label: {
                        toolTileLabel(icon: "paintbrush.pointed", label: "取名")
                    }.buttonStyle(KyPressButtonStyle())
                    toolTile("zeji", icon: "calendar.badge.checkmark",
                             label: "择日")
                    toolTile("classics", icon: "star", label: "收藏")
                    toolTile("forecast", icon: "note.text", label: "记录")
                }
                .padding(.vertical, 2)
            }
        }
    }

    private func toolTile(_ id: String, icon: String,
                          label: String) -> some View {
        toolLink(id) { toolTileLabel(icon: icon, label: label) }
    }

    private func toolTileLabel(icon: String, label: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(KanyuV6.Xuan.goldLine)
            Text(label.scriptConverted)
                .font(.caption.weight(.medium))
                .foregroundStyle(Ky.ink)
        }
        .frame(width: KanyuV6.Xuan.toolTileSize,
               height: KanyuV6.Xuan.toolTileSize + 14)
        .background(KanyuV6.Xuan.creamCard)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .strokeBorder(KanyuV6.Xuan.goldLine.opacity(0.45),
                          lineWidth: 0.7))
        .contentShape(Rectangle())
    }

    private var allToolsLink: some View {
        NavigationLink { AllToolsView(selectedTab: $selectedTab) } label: {
            HStack(spacing: 12) {
                Image(systemName: "square.grid.2x2.fill")
                    .foregroundStyle(KanyuV6.Xuan.pine)
                VStack(alignment: .leading, spacing: 2) {
                    Text("全部工具".scriptConverted)
                        .font(.headline).foregroundStyle(Ky.ink)
                    Text("\(AllToolsData.allItems.count) 项专项工具 · 搜索与分类".scriptConverted)
                        .font(.caption).foregroundStyle(Ky.sub)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(Ky.sub)
            }
            .padding(KanyuV6.Metric.cardInset)
            .background(KanyuV6.Xuan.creamCard)
            .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Xuan.gridCardRadius,
                                        style: .continuous))
            .contentShape(Rectangle())
        }.buttonStyle(KyPressButtonStyle())
    }

    // MARK: 专业工作台 / 使用指南快捷入口（669 UI 回归入口保留）
    private var quickLinks: some View {
        HStack(spacing: 12) {
            NavigationLink { ProfessionalWorkbenchView() } label: {
                quickLinkLabel(icon: "wrench.and.screwdriver.fill",
                               title: "专业工作台",
                               sub: "Pro 工具与证据")
            }
            .buttonStyle(KyPressButtonStyle())
            .accessibilityIdentifier("home.professional")
            NavigationLink { LearningCenterView() } label: {
                quickLinkLabel(icon: "book.closed.fill",
                               title: "白话使用指南",
                               sub: "入门步骤与术语")
            }
            .buttonStyle(KyPressButtonStyle())
            .accessibilityIdentifier("home.learning")
        }
    }

    private func quickLinkLabel(icon: String, title: String,
                                sub: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(KanyuV6.Xuan.pine)
            VStack(alignment: .leading, spacing: 2) {
                Text(title.scriptConverted)
                    .font(.headline).foregroundStyle(Ky.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text(sub.scriptConverted)
                    .font(.caption).foregroundStyle(Ky.sub)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").foregroundStyle(Ky.sub)
        }
        .padding(KanyuV6.Metric.cardInset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(KanyuV6.Xuan.creamCard)
        .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Xuan.gridCardRadius,
                                    style: .continuous))
        .contentShape(Rectangle())
    }

    // MARK: 小件
    private func sealTag(_ text: String) -> some View {
        Text(text.scriptConverted)
            .font(.caption.weight(.bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 5).padding(.vertical, 7)
            .background(KanyuV6.Xuan.sealRed,
                        in: RoundedRectangle(cornerRadius: 6,
                                             style: .continuous))
            .accessibilityHidden(true)
    }

    private func taijiBadge(size: CGFloat) -> some View {
        ZStack {
            Circle().fill(KanyuV6.Xuan.creamCard)
            Circle().strokeBorder(KanyuV6.Xuan.goldLine, lineWidth: 2.5)
            ForEach(0..<8, id: \.self) { i in
                RoundedRectangle(cornerRadius: 1)
                    .fill(KanyuV6.Xuan.goldLine)
                    .frame(width: size * 0.045, height: size * 0.11)
                    .offset(y: -size * 0.40)
                    .rotationEffect(.degrees(Double(i) * 45))
            }
            Image(systemName: "yinyang")
                .font(.system(size: size * 0.52))
                .foregroundStyle(KanyuV6.Xuan.pineDeep)
        }
        .frame(width: size, height: size)
    }

    @ViewBuilder
    private func toolLink<Label: View>(
        _ id: String, @ViewBuilder label: () -> Label
    ) -> some View {
        if let item = AllToolsData.item(for: id) {
            NavigationLink { ContextualToolDestination(item: item) } label: {
                label()
            }
            .buttonStyle(KyPressButtonStyle())
            .simultaneousGesture(TapGesture().onEnded { _ in
                AllToolsData.recordRecent(
                    tool: id, ownerID: peopleStore.currentPerson?.id)
            })
        } else {
            label()
        }
    }

    private var personPickerSheet: some View {
        NavigationStack {
            List(peopleStore.people) { p in
                Button {
                    peopleStore.setCurrentPerson(p)
                    showingPersonPicker = false
                } label: {
                    HStack(spacing: 10) {
                        Text(p.name.isEmpty ? "命" : String(p.name.prefix(1)))
                            .font(.system(.headline, design: .serif))
                            .foregroundStyle(KanyuV6.Xuan.pine)
                            .frame(width: 36, height: 36)
                            .background(KanyuV6.Xuan.pine.opacity(0.14),
                                        in: Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text(p.name.isEmpty ? "未命名" : p.name)
                                .font(.subheadline).fontWeight(.semibold)
                                .foregroundStyle(Ky.ink)
                            Text(p.relation.isEmpty ? "点击设为当前命主" : p.relation)
                                .font(.caption2).foregroundStyle(Ky.sub)
                        }
                        Spacer()
                        if peopleStore.currentPersonId == p.id {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(KanyuV6.Xuan.pine)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
            .navigationTitle(Text("切换命主".scriptConverted))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { showingPersonPicker = false }
                        .foregroundStyle(KanyuV6.Xuan.pine)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
