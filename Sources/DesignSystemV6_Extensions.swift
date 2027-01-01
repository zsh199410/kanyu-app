//
//  DesignSystemV6_Extensions.swift
//  Kanyu (UI 2.0)
//
//  《三术合参 UI 2.0》设计系统 V6 扩展规范（基线：build-128）
//  视觉方向：A（宋纸青黛为主 #F6F1E6 · 暗夜玄金为辅 #111317）
//  核心职责：在不破坏现有 DesignSystemV2 (v5) 任何语义色值与组件签名的前提下，
//  增量提供 UI 2.0 所需的 12 个前沿标准组件与 Apple 2026 Spatial Bento 排版规范。
//

import SwiftUI
import UIKit

// MARK: - 1. DesignSystemV6 尺寸与排版令牌 (Layout & Typography Tokens)

enum KyV6 {
    // 663 UI: alias the 662 KanyuV6 tokens so home components and
    // professional pages share one spacing/radius/target scale.
    static let pageHorizontalMargin: CGFloat = KanyuV6.Metric.pageInset
    static let cardCornerSmall: CGFloat = KanyuV6.Metric.innerRadius
    static let sectionSpacing: CGFloat = KanyuV6.Metric.spaceM
    static let minTapTarget: CGFloat = KanyuV6.Metric.minimumHitTarget

    /// 触感引擎（模拟机械罗盘微阻尼刻度感；与仓内内联写法同款，在调用线程执行，首击无 prepare 可能偏弱）
    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        let gen = UIImpactFeedbackGenerator(style: style)
        gen.impactOccurred()
    }

    /// 选择刻度触感（分段/页签切换，与 impact 分级：选择轻、点按实）
    static func selection() {
        UISelectionFeedbackGenerator().selectionChanged()
    }

    /// 破坏性确认触感（删除/清除/覆盖导入落定前一记警告，不滥用于普通点按）
    static func warning() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }

    /// 成功落定触感＋读屏播报（存入/保存/登记/复制/生成成功一记，与 warning 对称，不滥用于普通点按；播报文案随简繁设置转换后传入）
    static func success(_ announcement: String? = nil) {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        if let announcement {
            AccessibilityNotification.Announcement(announcement).post()
        }
    }

    /// 失败落定触感＋读屏播报（备份/识别/导出/海报写入失败一记 error 触感并播报原因，与 success 对称，不滥用于普通点按）
    static func failure(_ announcement: String? = nil) {
        UINotificationFeedbackGenerator().notificationOccurred(.error)
        if let announcement {
            AccessibilityNotification.Announcement(announcement).post()
        }
    }
}

extension Binding where Value == Set<String> {
    /// 展开卡绑定：展开/收起一记轻触感（与紫微/解读展开卡同款），集合存已展开键
    func kyDisclosure(_ key: String) -> Binding<Bool> {
        Binding<Bool>(
            get: { wrappedValue.contains(key) },
            set: { expanded in
                KyV6.impact(.light)
                if expanded { wrappedValue.insert(key) } else { wrappedValue.remove(key) }
            }
        )
    }
}

// MARK: - 2. 首页 01 层：品牌导航与全局个人中心入口 (KyProfileHeader)

struct KyProfileHeader: View {
    let subtitle: String
    let activePersonName: String
    let onTapProfile: () -> Void

    var body: some View {
        HStack(spacing: KanyuV6.Metric.rowGap) {
            AppLogoView(size: 40)

            VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceXS) {
                Text("浑天定盘 · 三术合参".scriptConverted)
                    .font(KanyuV6.Typography.sectionTitle)
                    .foregroundStyle(Ky.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text(subtitle)
                    .font(KanyuV6.Typography.caption)
                    .foregroundStyle(Ky.sub)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 4)

            // 全局个人中心入口（恢复 MyView 可达性，保证 44x44pt 最小点击区域）
            Button {
                KyV6.impact(.light)
                onTapProfile()
            } label: {
                ZStack {
                    Circle()
                        .fill(Ky.elevated)
                        .frame(width: 40, height: 40)
                        .overlay(Circle().strokeBorder(Ky.gold.opacity(0.6),
                                                       lineWidth: KanyuV6.Metric.hairline))
                    if activePersonName.isEmpty {
                        Image(systemName: "person.crop.circle")
                            .font(KanyuV6.Typography.iconTileGlyph)
                            .foregroundStyle(Ky.qingdai)
                    } else {
                        Text(String(activePersonName.prefix(1)))
                            .font(.system(.headline, design: .serif).weight(.semibold))
                            .foregroundStyle(Ky.qingdai)
                    }
                }
                .frame(width: KyV6.minTapTarget, height: KyV6.minTapTarget)
                .contentShape(Rectangle())
            }
            .buttonStyle(KyPressButtonStyle())
            .accessibilityLabel("个人中心与全局设置".scriptConverted)
        }
    }
}

// MARK: - 3. 首页 02 层：当前命主智能中枢卡 (KyPersonSwitcher)

struct KyPersonSwitcher: View {
    let person: Person?
    let baziSummary: String
    let dayMasterElement: String // 木/火/土/金/水
    let onSwitchPerson: () -> Void
    let onNewPerson: () -> Void
    let onOpenDetail: () -> Void

    // 日主五行色复用 KyV2.wuxingColors（土赭金／金苍金分色），不自立映射
    private var elementTint: Color {
        KyV2.color(forElement: dayMasterElement)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: KanyuV6.Metric.rowGap) {
            if let p = person {
                HStack(alignment: .center, spacing: KanyuV6.Metric.rowGap) {
                    // 命主五行徽章头像
                    Button(action: onOpenDetail) {
                        ZStack {
                            RoundedRectangle(cornerRadius: KanyuV6.Metric.buttonRadius, style: .continuous)
                                .fill(elementTint.opacity(0.14))
                                .frame(width: 52, height: 52)
                                .overlay(
                                    RoundedRectangle(cornerRadius: KanyuV6.Metric.buttonRadius, style: .continuous)
                                        .strokeBorder(elementTint.opacity(0.6),
                                                      lineWidth: KanyuV6.Metric.hairline)
                                )
                            Text(String(p.name.prefix(1)))
                                .font(.system(.title3, design: .serif).weight(.semibold))
                                .foregroundStyle(elementTint)
                        }
                    }
                    .buttonStyle(KyPressButtonStyle())

                    VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceXS) {
                        Text(p.name.isEmpty ? "未命名" : p.name)
                            .font(.system(.headline, design: .serif).weight(.semibold))
                            .foregroundStyle(Ky.ink)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityAddTraits(.isHeader)
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: KanyuV6.Metric.spaceS) { personBadges(p) }
                            VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceXS) { personBadges(p) }
                        }
                        Text(baziSummary.scriptConverted)
                            .font(KanyuV6.Typography.caption)
                            .foregroundStyle(Ky.sub)
                            .lineSpacing(KanyuV6.Typography.noteLineSpacing)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .layoutPriority(1)

                    // 切换命主与新建按钮
                    VStack(spacing: KanyuV6.Metric.spaceS) {
                        Button {
                            KyV6.impact(.light)
                            onSwitchPerson()
                        } label: {
                            Image(systemName: "arrow.left.arrow.right")
                                .font(.system(size: KanyuV6.Metric.iconGlyphSize, weight: .semibold))
                                .foregroundStyle(Ky.qingdai)
                                .frame(width: KyV6.minTapTarget, height: KyV6.minTapTarget)
                                .background(Ky.elevated)
                                .clipShape(Circle())
                                .overlay(Circle().strokeBorder(Ky.line,
                                                               lineWidth: KanyuV6.Metric.hairline)
                                            .allowsHitTesting(false))
                        }
                        .buttonStyle(KyPressButtonStyle())
                        .accessibilityLabel("切换命主".scriptConverted)
                        Button {
                            KyV6.impact(.light)
                            onNewPerson()
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(Ky.ink)
                                .frame(width: KyV6.minTapTarget, height: KyV6.minTapTarget)
                                .background(Ky.elevated)
                                .clipShape(Circle())
                                .overlay(Circle().strokeBorder(Ky.line,
                                                               lineWidth: KanyuV6.Metric.hairline)
                                            .allowsHitTesting(false))
                        }
                        .buttonStyle(KyPressButtonStyle())
                        .accessibilityLabel("快速新建档案".scriptConverted)
                    }
                }
            } else {
                // 空档案引导态
                HStack(spacing: KanyuV6.Metric.rowGap) {
                    Image(systemName: "person.badge.plus")
                        .font(.title3.weight(.medium))
                        .foregroundStyle(Ky.qingdai)
                        .accessibilityHidden(true)
                        .frame(width: 48, height: 48)
                        .background(Ky.elevated)
                        .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous))
                    VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceXS) {
                        Text("尚未建立命主档案".scriptConverted)
                            .font(KanyuV6.Typography.sectionTitle)
                            .foregroundStyle(Ky.ink)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("建档后，八字、紫微、合参及个人择吉将自动联动".scriptConverted)
                            .font(KanyuV6.Typography.caption)
                            .foregroundStyle(Ky.sub)
                            .lineSpacing(KanyuV6.Typography.noteLineSpacing)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer()
                    Button(action: onNewPerson) { Text("立即建档".scriptConverted) }
                        .buttonStyle(KySecondaryButton())
                }
            }
        }
        .kyCard()
    }

    @ViewBuilder
    private func personBadges(_ p: Person) -> some View {
                            if !p.relation.isEmpty {
                                KyBadge(text: p.relation, color: Ky.qingdai)
                            }
                            if p.gender == "M" {
                                KyBadge(text: "乾造", color: Ky.gold)
                            } else if p.gender == "F" {
                                KyBadge(text: "坤造", color: Ky.gold)
                            }
                            if !dayMasterElement.isEmpty {
                                KyBadge(text: "日主" + dayMasterElement, color: elementTint)
                            }
    }
}

// MARK: - 4. 通用分组容器与指标卡片 (KyHomeSection & KyMetricCard)

struct KyHomeSection<Content: View>: View {
    let title: String
    let trailing: String
    var onTrailingTap: (() -> Void)? = nil
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: KanyuV6.Metric.rowGap) {
            HStack(alignment: .firstTextBaseline) {
                KySectionTitle(title: title, trailing: onTrailingTap == nil ? trailing : "")
                if let action = onTrailingTap, !trailing.isEmpty {
                    Button(action: action) {
                        HStack(spacing: KanyuV6.Metric.spaceXS) {
                            Text(trailing)
                            Image(systemName: "chevron.right").accessibilityHidden(true)
                        }
                        .font(KanyuV6.Typography.caption.weight(.medium))
                        .foregroundStyle(Ky.qingdai)
                        .frame(minHeight: KyV6.minTapTarget)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(KyPressButtonStyle())
                }
            }
            content()
        }
    }
}

struct KyMetricCard: View {
    let label: String
    let value: String
    var badgeText: String = ""
    var tint: Color = Ky.qingdai

    var body: some View {
        VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceS) {
            HStack(spacing: KanyuV6.Metric.spaceS) {
                Text(label)
                    .font(KanyuV6.Typography.caption.weight(.medium))
                    .foregroundStyle(Ky.sub)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
                if !badgeText.isEmpty {
                    KyBadge(text: badgeText, color: tint)
                }
            }
            Text(value)
                .font(.system(.headline, design: .serif).weight(.semibold))
                .foregroundStyle(Ky.ink)
                .lineSpacing(KanyuV6.Typography.noteLineSpacing)
                .fixedSize(horizontal: false, vertical: true)
        }
        .kySubCard()
        .accessibilityElement(children: .combine)
    }
}

// MARK: - 5. 横向岁运时间轴与双编码图例 (KyTimeline & KyChartLegend)

struct KyTimelineItem: Identifiable {
    let id: String
    let topText: String     // 年份，如 "2020"（严禁千分位逗号）
    let mainText: String    // 干支，如 "壬申"
    let subText: String     // 十神或大限宫名，如 "七杀"
    let isCurrent: Bool
    let isFavorable: Bool?  // true: 喜, false: 忌, nil: 平
}

struct KyTimeline: View {
    let items: [KyTimelineItem]
    @Binding var selectedID: String
    var onSelect: ((KyTimelineItem) -> Void)? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor

    var body: some View {
        // 选中步（当运/SceneStorage 恢复）常在屏外：进页与选中变化时自动滚入视野居中
        ScrollViewReader { proxy in
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: KanyuV6.Metric.spaceS) {
                ForEach(items) { item in
                    let isSel = item.id == selectedID
                    Button {
                        KyV6.impact(.light)
                        selectedID = item.id
                        onSelect?(item)
                    } label: {
                        VStack(spacing: KanyuV6.Metric.spaceXS) {
                            HStack(spacing: KanyuV6.Metric.chartAxisGap) {
                                Text(item.topText)
                                    .font(KyV2.tabular(11, weight: .medium))
                                    .foregroundStyle(isSel ? Ky.bg.opacity(0.9) : Ky.sub)
                                // 无色区分开启时选中步加勾形标记，不只靠底色
                                if differentiateWithoutColor && isSel {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundStyle(Ky.bg)
                                        .accessibilityHidden(true)
                                }
                                if item.isCurrent {
                                    Text("当运".scriptConverted)
                                        .font(.system(size: 9, weight: .bold))
                                        .padding(.horizontal, KanyuV6.Metric.spaceXS)
                                        .padding(.vertical, 1)
                                        .background(isSel ? Ky.bg.opacity(0.25) : Ky.cinnabar.opacity(0.15))
                                        .foregroundStyle(isSel ? Ky.bg : Ky.cinnabar)
                                        .clipShape(RoundedRectangle(cornerRadius: 4))
                                }
                            }
                            Text(item.mainText)
                                .font(.system(.headline, design: .serif).weight(.semibold))
                                .foregroundStyle(isSel ? Ky.bg : Ky.ink)
                            HStack(spacing: KanyuV6.Metric.chartAxisGap) {
                                Text(item.subText)
                                    .font(KanyuV6.Typography.footnote)
                                    .foregroundStyle(isSel ? Ky.bg.opacity(0.9) : Ky.sub)
                                if let fav = item.isFavorable {
                                    Text(fav ? "✓" : "×")
                                        .font(KanyuV6.Typography.footnote.weight(.bold))
                                        .foregroundStyle(isSel ? Ky.bg : (fav ? Ky.cinnabar : Ky.sub))
                                }
                            }
                        }
                        .frame(minWidth: 72, minHeight: 68)
                        .padding(.horizontal, KanyuV6.Metric.spaceS)
                        .padding(.vertical, KanyuV6.Metric.spaceS)
                        .background(isSel ? Ky.qingdai : Ky.card)
                        .clipShape(RoundedRectangle(cornerRadius: KyV6.cardCornerSmall, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: KyV6.cardCornerSmall, style: .continuous)
                                .strokeBorder(item.isCurrent && !isSel ? Ky.cinnabar.opacity(0.6) : Ky.line,
                                          lineWidth: item.isCurrent ? 1.2 : KanyuV6.Metric.hairline)
                        )
                    }
                    .buttonStyle(KyPressButtonStyle())
                    .accessibilityLabel("\(item.topText)，\(item.mainText)，\(item.subText)\(item.isCurrent ? "，当运" : "")\(item.isFavorable == true ? "，喜" : (item.isFavorable == false ? "，忌" : ""))")
                    .accessibilityAddTraits(isSel ? .isSelected : [])
                    .id(item.id)
                }
            }
            .padding(.vertical, KanyuV6.Metric.spaceXS)
        }
        .onAppear {
            if !selectedID.isEmpty {
                DispatchQueue.main.async { proxy.scrollTo(selectedID, anchor: .center) }
            }
        }
        .onChange(of: selectedID) { _, id in
            guard !id.isEmpty else { return }
            withAnimation(reduceMotion ? nil : KyMotion.toggle) { proxy.scrollTo(id, anchor: .center) }
        }
        }
    }
}

struct KyChartLegend: View {
    let items: [(symbol: String, name: String, color: Color, valueText: String)]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: KanyuV6.Metric.rowGap) {
                ForEach(items.indices, id: \.self) { idx in
                    let it = items[idx]
                    HStack(spacing: KanyuV6.Metric.spaceXS) {
                        Circle()
                            .fill(it.color)
                            .frame(width: KanyuV6.Metric.legendDotSize, height: KanyuV6.Metric.legendDotSize)
                            .accessibilityHidden(true)
                        Text("\(it.symbol)\(it.name)")
                            .font(KanyuV6.Typography.caption.weight(.medium))
                            .foregroundStyle(Ky.ink)
                            .lineLimit(1).minimumScaleFactor(KanyuV6.Metric.minimumScaleFactor)
                        if !it.valueText.isEmpty {
                            Text(it.valueText)
                                .font(KyV2.tabular(11, weight: .semibold))
                                .foregroundStyle(Ky.sub)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }
}

// MARK: - 6. 搜索栏、过滤胶囊、空状态、加载态与设置行

struct KySearchBar: View {
    @Binding var text: String
    var placeholder: String = "搜索命例、古籍条文或专项工具…"
    var onSubmit: (() -> Void)? = nil
    // 焦点态驱动描边（与 kyFormField 同口径）；搜索键收键盘
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: KanyuV6.Metric.spaceS) {
            Image(systemName: "magnifyingglass")
                .font(.body.weight(.medium))
                .foregroundStyle(Ky.sub)
                .accessibilityHidden(true)
            TextField(placeholder.scriptConverted, text: $text)
                .font(KanyuV6.Typography.rowDetail)
                .foregroundStyle(Ky.ink)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .focused($focused)
                .onSubmit { focused = false; onSubmit?() }
            if !text.isEmpty {
                Button {
                    KyV6.impact(.light)
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.body)
                        .foregroundStyle(Ky.sub)
                        .frame(width: KyV6.minTapTarget, height: KyV6.minTapTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(KyPressButtonStyle())
                .accessibilityLabel("清除搜索".scriptConverted)
            }
        }
        .padding(.leading, KanyuV6.Metric.spaceM)
        .padding(.trailing, KanyuV6.Metric.spaceXS)
        .frame(minHeight: KanyuV6.Metric.buttonHeight)
        .background(Ky.elevated)
        .clipShape(RoundedRectangle(cornerRadius: KyV6.cardCornerSmall, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: KyV6.cardCornerSmall, style: .continuous)
                    .strokeBorder(focused ? Ky.qingdai : Ky.line,
                                  lineWidth: focused ? KanyuV6.Metric.fieldFocusWidth : KanyuV6.Metric.hairline)
                    .allowsHitTesting(false))
        .shadow(color: .black.opacity(KanyuV6.Metric.searchShadowOpacity),
                radius: KanyuV6.Metric.searchShadowRadius,
                y: KanyuV6.Metric.searchShadowY)
    }
}

// 687 UI: unified form field chrome — elevated paper fill,
// inner radius, hairline border; focus turns the border qingdai
// at twice the hairline. Replaces system roundedBorder on
// entry surfaces so fields match the birth-name field chrome.
extension View {
    func kyFormField(focused: Bool = false) -> some View {
        self
            .padding(.horizontal, KanyuV6.Metric.rowGap)
            .padding(.vertical, KanyuV6.Metric.spaceS)
            .frame(minHeight: KanyuV6.Metric.fieldMinHeight)
            .background(Ky.elevated)
            .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Metric.fieldRadius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: KanyuV6.Metric.fieldRadius, style: .continuous)
                .stroke(focused ? Ky.qingdai : Ky.line,
                        lineWidth: focused ? KanyuV6.Metric.fieldFocusWidth : KanyuV6.Metric.hairline)
                .allowsHitTesting(false))
    }
}

struct KyFilterBar: View {
    let options: [(title: String, count: Int?)]
    @Binding var selectedIndex: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor

    var body: some View {
        // 选中胶囊可能在屏外（恢复态/程序改选）：进页与选中变化时自动滚入视野居中
        ScrollViewReader { proxy in
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: KanyuV6.Metric.spaceS) {
                ForEach(options.indices, id: \.self) { idx in
                    let active = selectedIndex == idx
                    let item = options[idx]
                    Button {
                        KyV6.impact(.light)
                        withAnimation(reduceMotion ? nil : KyMotion.toggle) {
                            selectedIndex = idx
                        }
                    } label: {
                        HStack(spacing: KanyuV6.Metric.spaceXS) {
                            // 无色区分开启时选中胶囊加勾形标记，不只靠底色
                            if differentiateWithoutColor && active {
                                Image(systemName: "checkmark")
                                    .font(.footnote.weight(.bold))
                                    .accessibilityHidden(true)
                            }
                            Text(item.title.scriptConverted)
                                .lineLimit(1).minimumScaleFactor(KanyuV6.Metric.minimumScaleFactor)
                            if let c = item.count {
                                Text("\(c)")
                                    .font(.footnote.monospacedDigit().weight(.bold))
                                    .opacity(KanyuV6.Metric.filterCountOpacity)
                                    // 计数变化时数字滚动，Reduce Motion 直切
                                    .contentTransition(.numericText(value: Double(c)))
                                    .animation(reduceMotion ? nil : KyMotion.toggle, value: c)
                            }
                        }
                        .font(.subheadline.weight(active ? .semibold : .medium))
                        .padding(.horizontal, KanyuV6.Metric.spaceM)
                        .frame(minHeight: KyV6.minTapTarget)
                        .background(active ? Ky.qingdai : Ky.elevated)
                        .foregroundStyle(active ? Ky.bg : Ky.ink)
                        .clipShape(Capsule())
                        .overlay(Capsule().strokeBorder(active ? Ky.qingdai : Ky.line,
                                                        lineWidth: KanyuV6.Metric.hairline)
                                    .allowsHitTesting(false))
                    }
                    .buttonStyle(KyPressButtonStyle())
                    .accessibilityAddTraits(active ? .isSelected : [])
                    .id(idx)
                }
            }
        }
        .onAppear {
            if options.indices.contains(selectedIndex) {
                DispatchQueue.main.async { proxy.scrollTo(selectedIndex, anchor: .center) }
            }
        }
        .onChange(of: selectedIndex) { _, idx in
            guard options.indices.contains(idx) else { return }
            withAnimation(reduceMotion ? nil : KyMotion.toggle) { proxy.scrollTo(idx, anchor: .center) }
        }
        }
    }
}

struct KyEmptyState: View {
    let icon: String
    let title: String
    let message: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: KanyuV6.Metric.rowGap) {
            Image(systemName: icon)
                .font(KanyuV6.Typography.emptyStateIcon)
                .foregroundStyle(Ky.gold)
                .frame(width: KanyuV6.Metric.iconTile, height: KanyuV6.Metric.iconTile)
                .background(Ky.elevated,
                            in: RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius,
                                                 style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius,
                                          style: .continuous)
                            .strokeBorder(Ky.line,
                                          lineWidth: KanyuV6.Metric.hairline)
                            .allowsHitTesting(false))
                .accessibilityHidden(true)
            // 标题与说明合并为一个读屏元素，动作钮保持独立可点
            VStack(spacing: KanyuV6.Metric.rowGap) {
                Text(title.scriptConverted)
                    .font(KanyuV6.Typography.rowTitle)
                    .foregroundStyle(Ky.ink)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    Text(message.scriptConverted)
                        .font(KanyuV6.Typography.rowDetail)
                        .foregroundStyle(Ky.sub)
                        .multilineTextAlignment(.center)
                        .lineSpacing(KanyuV6.Typography.calloutLineSpacing)
                        .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            if let btn = actionTitle, let act = action {
                Button { KyV6.impact(.light); act() } label: { Text(btn.scriptConverted) }
                    .buttonStyle(KySecondaryButton())
                    .padding(.top, KanyuV6.Metric.spaceXS)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, KanyuV6.Metric.sectionGap)
        .kyCard()
    }
}

struct KyLoadingState: View {
    var title: String = "正在推演盘面与核对典籍…"

    var body: some View {
        HStack(spacing: KanyuV6.Metric.rowGap) {
            ProgressView()
                .tint(Ky.qingdai)
                .accessibilityHidden(true)
            Text(title.scriptConverted)
                .font(KanyuV6.Typography.rowDetail.weight(.medium))
                .foregroundStyle(Ky.sub)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, KanyuV6.Metric.spaceM)
        .kyCard()
        // 加载提示合并为一个读屏元素，转圈已隐藏、只读提示文案
        .accessibilityElement(children: .combine)
    }
}

struct KySettingsRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let tint: Color
    var trailingText: String = ""
    var onTap: (() -> Void)? = nil

    var body: some View {
        settingsRowContent
    }

    @ViewBuilder
    private var settingsRowContent: some View {
        if let tap = onTap {
            Button(action: tap) {
                rowBody
            }
            .buttonStyle(KyPressButtonStyle())
        } else {
            rowBody
        }
    }

    private var rowBody: some View {
        HStack(spacing: KanyuV6.Metric.rowGap) {
            Image(systemName: icon)
                .font(KanyuV6.Typography.iconTileGlyph)
                .foregroundStyle(tint)
                .accessibilityHidden(true)
                .frame(width: KanyuV6.Metric.iconTile, height: KanyuV6.Metric.iconTile)
                .background(tint.opacity(KanyuV6.Metric.tintFillOpacity))
                .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius, style: .continuous)
                            .strokeBorder(tint.opacity(KanyuV6.Metric.cardStrokeOpacity), lineWidth: KanyuV6.Metric.hairline)
                            .allowsHitTesting(false))

            VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceXS) {
                Text(title.scriptConverted)
                    .font(KanyuV6.Typography.rowTitle)
                    .foregroundStyle(Ky.ink)
                    .fixedSize(horizontal: false, vertical: true)
                if !subtitle.isEmpty {
                    Text(subtitle.scriptConverted)
                        .font(KanyuV6.Typography.caption)
                        .foregroundStyle(Ky.sub)
                        .lineSpacing(KanyuV6.Typography.noteLineSpacing)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Spacer()

            if !trailingText.isEmpty {
                Text(trailingText)
                    .font(KanyuV6.Typography.caption.weight(.medium))
                    .foregroundStyle(Ky.sub)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if onTap != nil {
                Image(systemName: "chevron.right").font(KanyuV6.Typography.rowChevron).foregroundStyle(Ky.sub).accessibilityHidden(true)
            }
        }
        .padding(.vertical, KanyuV6.Metric.spaceXS)
        .frame(minHeight: KyV6.minTapTarget)
        .contentShape(Rectangle())
    }
}

// MARK: - 7. 底部抽屉（KyBottomSheet，第 12 个组件）

/// 底部抽屉：复用 BaziModule.swift:1207 的 .sheet＋.presentationDetents([.medium, .large]) 模式。
/// 用法：在调用方以 .sheet(isPresented:) 弹出 KyBottomSheet(title:) { 词条内容 }，
/// 或用 .kyBottomSheet(isPresented:title:) 修饰符。支撑「点击干支／十神弹词条释义」与 P1 详批抽屉；
/// 不新增 fullScreenCover，不加动态阴影。
struct KyBottomSheet<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                content()
                    .padding(.horizontal, KanyuV6.Metric.pageInset)
                    .padding(.vertical, KanyuV6.Metric.spaceM)
            }
            .background(Ky.bg)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Ky.bg, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Ky.qingdai)
                        .frame(minHeight: KyV6.minTapTarget)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(KanyuV6.Metric.cardRadius)
        .presentationBackground(Ky.bg)
        // 半高时优先滚动抽屉内容，不先把抽屉拖满再滚
        .presentationContentInteraction(.scrolls)
    }
}

extension View {
    /// 以底部抽屉弹出任意内容（与 KyBottomSheet 同款 detents）。
    func kyBottomSheet<SheetContent: View>(isPresented: Binding<Bool>, title: String, backgroundInteraction: Bool = false, @ViewBuilder content: @escaping () -> SheetContent) -> some View {
        self.sheet(isPresented: isPresented) {
            KyBottomSheet(title: title, content: content)
                // 宫位详情类抽屉打开时可点盘面另一宫直接切换（同紫微方盘既有做法）；
                // 词条释义类保持关闭，免得背景点选叠出第二层抽屉
                .presentationBackgroundInteraction(backgroundInteraction ? .enabled : .disabled)
        }
    }
}

// MARK: - 8. 海报预览放大查看（739）

/// 海报预览点按放大：1080 宽长图按屏宽缩放后小字难读，
/// 此前全仓无捏合缩放。点按弹出大图页，原生捏合
/// 1–4 倍＋双击放大/还原＋拖动平移；用 .sheet 大档
/// 呈现，不新增 fullScreenCover。右下角放大徽标为
/// 可点提示，读屏以按钮 trait＋命名动作同达。
struct KyZoomablePreviewModifier: ViewModifier {
    let image: UIImage
    @State private var showing = false

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .bottomTrailing) {
                Image(systemName: "plus.magnifyingglass")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Ky.qingdai)
                    .padding(KanyuV6.Metric.spaceS)
                    .background(Ky.elevated)
                    .clipShape(Circle())
                    .padding(KanyuV6.Metric.spaceS)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
            .onTapGesture { showing = true }
            .accessibilityAddTraits(.isButton)
            .accessibilityHint("点按放大查看海报".scriptConverted)
            .accessibilityAction(named: "放大查看海报".scriptConverted) { showing = true }
            .sheet(isPresented: $showing) {
                ZStack(alignment: .topTrailing) {
                    Ky.bg.ignoresSafeArea()
                    KyZoomableImageView(image: image)
                        .ignoresSafeArea()
                        .accessibilityLabel("海报放大图".scriptConverted)
                        .accessibilityIgnoresInvertColors(true)
                    Button {
                        showing = false
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundStyle(Ky.qingdai)
                            .frame(width: KanyuV6.Metric.minimumHitTarget, height: KanyuV6.Metric.minimumHitTarget)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("关闭放大预览".scriptConverted)
                    .padding(KanyuV6.Metric.spaceS)
                }
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(KanyuV6.Metric.cardRadius)
                .presentationBackground(Ky.bg)
                .presentationContentInteraction(.scrolls)
            }
    }
}

/// UIScrollView 原生缩放承载：SwiftUI 捏合/拖动手势与
/// 外层 ScrollView 滚动相争，原生缩放平移与回弹最稳。
struct KyZoomableImageView: UIViewRepresentable {
    static let minimumZoomScale: CGFloat = 1
    static let maximumZoomScale: CGFloat = 4
    let image: UIImage

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> KyZoomScrollView {
        let scrollView = KyZoomScrollView()
        scrollView.delegate = context.coordinator
        scrollView.minimumZoomScale = Self.minimumZoomScale
        scrollView.maximumZoomScale = Self.maximumZoomScale
        scrollView.showsVerticalScrollIndicator = false
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.backgroundColor = .clear
        scrollView.imageView.image = image
        let doubleTap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleDoubleTap(_:)))
        doubleTap.numberOfTapsRequired = 2
        scrollView.addGestureRecognizer(doubleTap)
        return scrollView
    }

    func updateUIView(_ scrollView: KyZoomScrollView, context: Context) {
        if scrollView.imageView.image !== image {
            scrollView.imageView.image = image
            scrollView.setZoomScale(Self.minimumZoomScale, animated: false)
        }
    }

    final class Coordinator: NSObject, UIScrollViewDelegate {
        func viewForZooming(in scrollView: UIScrollView) -> UIView? {
            (scrollView as? KyZoomScrollView)?.imageView
        }

        func scrollViewDidZoom(_ scrollView: UIScrollView) {
            // 放大后内容小于视口的轴向居中，不贴边偏置
            let offsetX = max((scrollView.bounds.width - scrollView.contentSize.width) / 2, 0)
            let offsetY = max((scrollView.bounds.height - scrollView.contentSize.height) / 2, 0)
            scrollView.contentInset = UIEdgeInsets(top: offsetY, left: offsetX, bottom: offsetY, right: offsetX)
        }

        @objc func handleDoubleTap(_ gesture: UITapGestureRecognizer) {
            guard let scrollView = gesture.view as? KyZoomScrollView else { return }
            if scrollView.zoomScale > scrollView.minimumZoomScale {
                scrollView.setZoomScale(scrollView.minimumZoomScale, animated: true)
            } else {
                let point = gesture.location(in: scrollView.imageView)
                let size = CGSize(width: scrollView.bounds.width / 2.5, height: scrollView.bounds.height / 2.5)
                scrollView.zoom(to: CGRect(x: point.x - size.width / 2, y: point.y - size.height / 2, width: size.width, height: size.height), animated: true)
            }
        }
    }
}

final class KyZoomScrollView: UIScrollView {
    let imageView = UIImageView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        imageView.contentMode = .scaleAspectFit
        addSubview(imageView)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        // 未缩放时图面贴合视口；缩放中不重置，免得平移被布局打断
        if zoomScale == minimumZoomScale {
            imageView.frame = bounds
            contentSize = bounds.size
            contentInset = .zero
        }
    }
}

extension View {
    func kyZoomablePreview(image: UIImage) -> some View {
        modifier(KyZoomablePreviewModifier(image: image))
    }
}
