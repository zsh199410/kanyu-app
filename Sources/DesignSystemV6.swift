import SwiftUI
import UIKit

/// Oriental Precision V6. Presentation-only; Ky palette, card and primary-button APIs bridge here.
enum KanyuV6 {
    enum Hex {
        static let woodLight: UInt32 = 0x3B6843
        static let fireLight: UInt32 = 0x9A2A22
        static let earthLight: UInt32 = 0x815638
        static let metalLight: UInt32 = 0x80601F
        static let waterLight: UInt32 = 0x1F4959
        static let woodDark: UInt32 = 0x8CB88F
        static let fireDark: UInt32 = 0xE98A76
        static let earthDark: UInt32 = 0xD0AB80
        static let metalDark: UInt32 = 0xD1AC53
        static let waterDark: UInt32 = 0x81B2C8
        static let paper: UInt32 = 0xF6F1E6
        static let ivory: UInt32 = 0xFCFBF7
        static let ink: UInt32 = 0x2B2723
        static let indigo: UInt32 = 0x1F4959
        static let cinnabar: UInt32 = 0x9A2A22
        static let bronze: UInt32 = 0x9E782F
        static let bronzeText: UInt32 = 0x80601F
        static let obsidian: UInt32 = 0x111317
        static let jadeCard: UInt32 = 0x1A1D23
        static let champagne: UInt32 = 0xD1AC53
        static let nightIndigo: UInt32 = 0x6CA2B8
        static let secondaryLight: UInt32 = 0x6D665D
        static let secondaryDark: UInt32 = 0xB5AEA2
        static let foregroundDark: UInt32 = 0xF2EBDD
        static let highlightLight: UInt32 = 0x2C5B6B
        static let highlightDark: UInt32 = 0xDABB76
        static let elevatedLight: UInt32 = 0xEFE9DA
        static let elevatedDark: UInt32 = 0x242830
        static let ruleLight: UInt32 = 0xE2D9C5
        static let ruleDark: UInt32 = 0x3B414B
    }
    private static let elementNames = ["木", "火", "土", "金", "水"]
    private static let elementLight: [UInt32] = [Hex.woodLight, Hex.fireLight, Hex.earthLight, Hex.metalLight, Hex.waterLight]
    private static let elementDark: [UInt32] = [Hex.woodDark, Hex.fireDark, Hex.earthDark, Hex.metalDark, Hex.waterDark]
    static var elementColors: [Color] {
        zip(elementLight, elementDark).map { Color.kyDyn($0.0, $0.1) }
    }
    static func elementColor(_ name: String, dark: Bool) -> Color? {
        guard let index = elementNames.firstIndex(of: name) else { return nil }
        return Color(rgb: (dark ? elementDark : elementLight)[index])
    }
    @MainActor static func readableForeground(on color: Color, scheme: ColorScheme) -> Color {
        let resolved = UIColor(color).resolvedColor(with: UITraitCollection(userInterfaceStyle: scheme == .dark ? .dark : .light))
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, alpha: CGFloat = 0
        guard resolved.getRed(&r, green: &g, blue: &b, alpha: &alpha) else { return scheme == .dark ? .black : .white }
        let base = scheme == .dark ? [26.0/255, 29.0/255, 35.0/255] : [252.0/255, 251.0/255, 247.0/255]
        let rgb = zip([Double(r), Double(g), Double(b)], base).map { pair in
            min(max(pair.0, 0), 1) * Double(alpha) + pair.1 * (1 - Double(alpha))
        }
        let linear = rgb.map { $0 <= 0.04045 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
        let luminance = linear[0] * 0.2126 + linear[1] * 0.7152 + linear[2] * 0.0722
        return (1.05 / (luminance + 0.05)) >= ((luminance + 0.05) / 0.05) ? .white : .black
    }
    enum Palette {
        static let paper = Color(rgb: Hex.paper)
        static let ivory = Color(rgb: Hex.ivory)
        static let ink = Color(rgb: Hex.ink)
        static let indigo = Color(rgb: Hex.indigo)
        static let cinnabar = Color(rgb: Hex.cinnabar)
        static let bronze = Color(rgb: Hex.bronze)
        static let bronzeText = Color(rgb: Hex.bronzeText)
        static let obsidian = Color(rgb: Hex.obsidian)
        static let jadeCard = Color(rgb: Hex.jadeCard)
        static let champagne = Color(rgb: Hex.champagne)
        static let nightIndigo = Color(rgb: Hex.nightIndigo)
    }
    enum Metric {
        static let pageInset: CGFloat = 20
        static let cardGap: CGFloat = 15
        static let cardInset: CGFloat = 16
        static let cardRadius: CGFloat = 18
        static let innerRadius: CGFloat = 12
        static let buttonRadius: CGFloat = 14
        static let buttonHeight: CGFloat = 52
        static let minimumHitTarget: CGFloat = 44
        static let hairline: CGFloat = 0.7
        static let pressScale: CGFloat = 0.97
        static let posterWidth: CGFloat = 540
        static let posterScale: CGFloat = 2
        static let posterTextInset: CGFloat = 32
        // 662 UI: 8pt spacing grid (4pt half-step for tight rows).
        static let spaceXS: CGFloat = 4
        static let spaceS: CGFloat = 8
        static let spaceM: CGFloat = 16
        static let spaceL: CGFloat = 24
        static let spaceXL: CGFloat = 32
        static let sectionGap: CGFloat = 24
        static let rowGap: CGFloat = 12
        static let cardShadowRadius: CGFloat = 10
        static let cardShadowY: CGFloat = 3
        static let chipHeight: CGFloat = 32
        /// Spacing scale on the 8pt grid (pure, for tests/audit).
        static let spacingScale: [CGFloat] = [spaceXS, spaceS, rowGap,
                                              spaceM, sectionGap, spaceXL]
    }
    enum Typography {
        // Semantic styles scale with Dynamic Type; 28/17/15/13 pt at the standard size.
        static let pageTitle = Font.system(.title, design: .serif).weight(.semibold)
        static let cardTitle = Font.system(.title3, design: .serif).weight(.semibold)
        static let body = Font.body
        static let detail = Font.subheadline
        static let evidence = Font.footnote
        static let numeric = Font.body.monospacedDigit()
        // 662 UI: full type ladder; every rung is a semantic style,
        // so Dynamic Type scales the whole ladder together.
        static let sectionTitle = Font.system(.headline, design: .serif).weight(.semibold)
        static let rowTitle = Font.body.weight(.semibold)
        static let rowDetail = Font.subheadline
        static let caption = Font.footnote
        static let footnote = Font.caption
        static let badge = Font.caption.weight(.semibold)
    }
    enum Motion {
        static let press = Animation.spring(response: 0.375, dampingFraction: 0.657)
        static let selection = Animation.spring(response: 0.375, dampingFraction: 0.657)
        static let disclosure = Animation.spring(response: 0.39, dampingFraction: 0.744)
        static let pop = Animation.spring(response: 0.276, dampingFraction: 0.351)
        static let fade = Animation.spring(response: 0.307, dampingFraction: 0.781)
        static let flyline = Animation.easeOut(duration: 0.45)
        // 662 UI: ui-motion presets named once, reused everywhere.
        static let soft = Animation.spring(response: 0.39, dampingFraction: 0.744)
        static let settle = Animation.spring(response: 0.375, dampingFraction: 0.657)
        /// Card entrance delay (pure): 40ms steps, capped at 240ms;
        /// Reduce Motion removes the stagger entirely.
        static func staggerDelay(index: Int, reduceMotion: Bool) -> Double {
            guard !reduceMotion, index > 0 else { return 0 }
            return min(Double(index) * 0.04, 0.24)
        }
    }
    struct Theme {
        let background: Color
        let card: Color
        let foreground: Color
        let secondary: Color
        let action: Color
        let actionForeground: Color
        let actionHighlight: Color
        let ornament: Color
        let rule: Color
        let elevated: Color
        static let light = Theme(background: Palette.paper, card: Palette.ivory,
            foreground: Palette.ink, secondary: Color(rgb: Hex.secondaryLight), action: Palette.indigo,
            actionForeground: .white, actionHighlight: Color(rgb: Hex.highlightLight),
            ornament: Palette.bronze, rule: Color(rgb: Hex.ruleLight),
            elevated: Color(rgb: Hex.elevatedLight))
        static let dark = Theme(background: Palette.obsidian, card: Palette.jadeCard,
            foreground: Color(rgb: Hex.foregroundDark), secondary: Color(rgb: Hex.secondaryDark), action: Palette.champagne,
            actionForeground: Palette.obsidian, actionHighlight: Color(rgb: Hex.highlightDark),
            ornament: Palette.champagne, rule: Color(rgb: Hex.ruleDark),
            elevated: Color(rgb: Hex.elevatedDark))
        static func resolved(_ scheme: ColorScheme) -> Theme { scheme == .dark ? .dark : .light }
    }
}

/// Opaque content surface used by the existing kyCard wrapper.
struct KanyuV6Card<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    private let content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }
    var body: some View {
        let theme = KanyuV6.Theme.resolved(scheme)
        content
            .padding(KanyuV6.Metric.cardInset)
            .background(theme.card)
            .clipShape(RoundedRectangle(cornerRadius: KanyuV6.Metric.cardRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: KanyuV6.Metric.cardRadius, style: .continuous)
                    .strokeBorder(contrast == .increased ? theme.foreground : theme.rule,
                                  lineWidth: contrast == .increased ? 1.4 : KanyuV6.Metric.hairline)
                    .allowsHitTesting(false)
            }
            .shadow(color: .black.opacity(scheme == .dark ? 0.28 : 0.06),
                    radius: KanyuV6.Metric.cardShadowRadius,
                    y: KanyuV6.Metric.cardShadowY)
    }
}

struct KanyuV6PrimaryButton: ButtonStyle {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        let theme = KanyuV6.Theme.resolved(scheme)
        configuration.label
            .font(.body.weight(.semibold))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16).padding(.vertical, 14)
            .frame(maxWidth: .infinity, minHeight: KanyuV6.Metric.buttonHeight)
            .foregroundStyle(enabled ? theme.actionForeground : theme.secondary)
            .background {
                RoundedRectangle(cornerRadius: KanyuV6.Metric.buttonRadius, style: .continuous)
                    .fill(LinearGradient(colors: enabled ? [theme.actionHighlight, theme.action] : [theme.rule, theme.rule],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
            }
            .scaleEffect(configuration.isPressed && !reduceMotion ? KanyuV6.Metric.pressScale : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(reduceMotion ? nil : KanyuV6.Motion.press, value: configuration.isPressed)
    }
}

/// Only for a floating control layer. Do not apply to scrolling content cards or exports.
struct KanyuV6FloatingSurface: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    @ViewBuilder func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        if reduceTransparency || contrast == .increased {
            content.background(KanyuV6.Theme.resolved(scheme).card, in: shape)
                .overlay(shape.strokeBorder(KanyuV6.Theme.resolved(scheme).foreground, lineWidth: 1).allowsHitTesting(false))
        } else if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: shape)
        } else {
            content.background(.regularMaterial, in: shape)
        }
    }
}

// MARK: - 662 UI component system (Song-paper, single theme)

/// Secondary button: elevated surface, hairline rule, ink text.
/// Same press feedback as primary (0.97 + settle spring).
struct KanyuV6SecondaryButton: ButtonStyle {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        let theme = KanyuV6.Theme.resolved(scheme)
        configuration.label
            .font(.body.weight(.medium))
            .multilineTextAlignment(.center)
            .padding(.horizontal, KanyuV6.Metric.spaceM)
            .padding(.vertical, KanyuV6.Metric.spaceS)
            .frame(minHeight: KanyuV6.Metric.minimumHitTarget)
            .foregroundStyle(enabled ? theme.foreground : theme.secondary)
            .background {
                RoundedRectangle(cornerRadius: KanyuV6.Metric.buttonRadius,
                                 style: .continuous)
                    .fill(theme.elevated)
                    .overlay {
                        RoundedRectangle(cornerRadius: KanyuV6.Metric.buttonRadius,
                                         style: .continuous)
                            .strokeBorder(theme.rule,
                                          lineWidth: KanyuV6.Metric.hairline)
                    }
            }
            .scaleEffect(configuration.isPressed && !reduceMotion
                         ? KanyuV6.Metric.pressScale : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(reduceMotion ? nil : KanyuV6.Motion.settle,
                       value: configuration.isPressed)
    }
}

/// Ghost button: text-only tertiary action, still a 44pt target.
struct KanyuV6GhostButton: ButtonStyle {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        let theme = KanyuV6.Theme.resolved(scheme)
        configuration.label
            .font(.subheadline.weight(.medium))
            .multilineTextAlignment(.center)
            .padding(.horizontal, KanyuV6.Metric.rowGap)
            .frame(minHeight: KanyuV6.Metric.minimumHitTarget)
            .foregroundStyle(enabled ? theme.action : theme.secondary)
            .scaleEffect(configuration.isPressed && !reduceMotion
                         ? KanyuV6.Metric.pressScale : 1)
            .opacity(configuration.isPressed ? 0.7 : 1)
            .animation(reduceMotion ? nil : KanyuV6.Motion.settle,
                       value: configuration.isPressed)
    }
}

/// Small capsule badge (counts, states). Text is never truncated.
struct KanyuV6Badge: View {
    let text: String
    var emphasized = false
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let theme = KanyuV6.Theme.resolved(scheme)
        Text(text)
            .font(KanyuV6.Typography.badge)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 10).padding(.vertical, 5)
            .foregroundStyle(emphasized ? theme.actionForeground
                                        : theme.foreground)
            .background(emphasized ? theme.action : theme.elevated,
                        in: Capsule())
            .overlay(Capsule().strokeBorder(
                emphasized ? theme.action : theme.rule,
                lineWidth: KanyuV6.Metric.hairline).allowsHitTesting(false))
    }
}

/// Section header: serif title + optional trailing note, one rhythm.
struct KanyuV6SectionHeader: View {
    let title: String
    var trailing: String? = nil
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let theme = KanyuV6.Theme.resolved(scheme)
        HStack(alignment: .firstTextBaseline, spacing: KanyuV6.Metric.spaceS) {
            Text(title).font(KanyuV6.Typography.sectionTitle)
                .foregroundStyle(theme.foreground)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: KanyuV6.Metric.spaceS)
            if let trailing {
                Text(trailing).font(KanyuV6.Typography.caption)
                    .foregroundStyle(theme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.top, KanyuV6.Metric.spaceS)
    }
}

/// Unified empty / error state: icon, title, plain-language note.
/// Callers place their action button right below it.
struct KanyuV6EmptyState: View {
    let symbol: String
    let title: String
    let message: String
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let theme = KanyuV6.Theme.resolved(scheme)
        VStack(alignment: .leading, spacing: KanyuV6.Metric.spaceS) {
            Image(systemName: symbol)
                .font(.title2.weight(.medium))
                .foregroundStyle(theme.action)
                .frame(width: 44, height: 44)
                .background(theme.elevated,
                            in: RoundedRectangle(
                                cornerRadius: KanyuV6.Metric.innerRadius,
                                style: .continuous))
                .accessibilityHidden(true)
            Text(title).font(KanyuV6.Typography.rowTitle)
                .foregroundStyle(theme.foreground)
                .fixedSize(horizontal: false, vertical: true)
            Text(message).font(KanyuV6.Typography.rowDetail)
                .foregroundStyle(theme.secondary)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// Hairline divider on the theme rule color.
struct KanyuV6Divider: View {
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        Rectangle()
            .fill(KanyuV6.Theme.resolved(scheme).rule)
            .frame(height: KanyuV6.Metric.hairline)
            .accessibilityHidden(true)
    }
}

/// Card entrance: fade + 8pt rise, staggered by index.
/// Reduce Motion shows content immediately, no offset.
struct KanyuV6Stagger: ViewModifier {
    let index: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false
    func body(content: Content) -> some View {
        content
            .opacity(appeared || reduceMotion ? 1 : 0)
            .offset(y: appeared || reduceMotion ? 0 : 8)
            .onAppear {
                guard !appeared else { return }
                if reduceMotion { appeared = true; return }
                withAnimation(KanyuV6.Motion.settle.delay(
                    KanyuV6.Motion.staggerDelay(index: index,
                                                reduceMotion: false))) {
                    appeared = true
                }
            }
    }
}

extension View {
    func kyStagger(_ index: Int) -> some View {
        modifier(KanyuV6Stagger(index: index))
    }
}

// MARK: - 669 玄理阁五图 UI 第一批令牌（素材+令牌+首页）
// 机主 2026-12-17 点选三术合参换玄理阁五图 UI。App 名保留
// 「三术合参」，只换视觉语言：宋纸底、墨绿、朱砂印章、金线。
extension KanyuV6 {
    enum Xuan {
        // 色板（浅/深双值，深色降饱和保可读）
        static let pine = Color.kyDyn(0x1E4D3B, 0x7FB69A)      // 墨绿
        static let pineDeep = Color.kyDyn(0x14382A, 0x1E4D3B)  // 深墨绿面
        static let sealRed = Color.kyDyn(0x9A2A22, 0xC0453A)   // 印章朱砂
        static let goldLine = Color.kyDyn(0xB08D4A, 0xD1AC53)  // 金线
        static let creamCard = Color.kyDyn(0xFBF6E9, 0x23262E) // 米白卡面
        static let riceGold = Color.kyDyn(0xF3E7C8, 0x2E2A20)  // 米金卡面
        // 首页几何（纯常量，供测试手算）
        static let heroHeight: CGFloat = 168
        static let gridCardRadius: CGFloat = 20
        static let medallionSize: CGFloat = 84
        static let toolTileSize: CGFloat = 64
        static let homeSectionGap: CGFloat = 18
        /// 四宫格/三色卡/工具行数量（参考图 01-home 固定版式）
        static let quadCount = 4
        static let trioCount = 3
        static let toolCount = 7
        // 八字页几何（670 第二批，参考图 02-bazi）
        static let baziHeroHeight: CGFloat = 132
        static let dayunCardWidth: CGFloat = 92
        /// 页签数：排盘/命局/大运/十神/五行/综合
        static let baziTabCount = 6
        // 紫微页（671 第三批，参考图 03-ziwei，恒紫）
        static let ziweiDeep = Color.kyDyn(0x2A1450, 0x1B0E38)   // 深紫面
        static let ziweiViolet = Color.kyDyn(0x5B3A9E, 0x8B6FD8) // 紫罗兰
        static let ziweiGold = Color.kyDyn(0xC9A227, 0xE3C566)   // 鎏金
        static let ziweiCream = Color.kyDyn(0xF5EDD8, 0xF5EDD8)  // 紫底米白字（双外观同值）
        static let ziweiHeroHeight: CGFloat = 150
        /// 十二宫圆盘直径（屏宽约 390 - 页边距 40 = 350，留呼吸位）
        static let ziweiWheelSize: CGFloat = 336
        /// 页签数：命盘/盘面解析/流年运势/三术合参
        static let ziweiTabCount = 4
        /// 盘式数：本命盘/大限/流年/流月
        static let ziweiModeCount = 4
        // 奇门页（672 第四批，参考图 04-qimen，恒棕）
        static let qimenDeep = Color.kyDyn(0x3A2415, 0x241608)   // 深棕面
        static let qimenBrown = Color.kyDyn(0x6B4226, 0xC08A5A)  // 棕金
        static let qimenGold = Color.kyDyn(0xC9A227, 0xE3C566)   // 鎏金
        static let qimenCream = Color.kyDyn(0xF5EDD8, 0xF5EDD8)  // 棕底米白字（双外观同值）
        static let qimenHeroHeight: CGFloat = 150
        /// 页签数：排盘/格局分析/用神分析/实战应用
        static let qimenTabCount = 4
        /// 多维解读行数：事业/财运/感情/健康/出行
        static let qimenMultiCount = 5
        /// 实战工作台卡数：择吉应期/方位布局/谋事策略
        static let qimenWorkCount = 3
    }
}
