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
        static let cardGap: CGFloat = 16
        static let cardInset: CGFloat = 16
        static let cardRadius: CGFloat = 20
        static let innerRadius: CGFloat = 14
        static let buttonRadius: CGFloat = 16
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
        static let cardShadowRadius: CGFloat = 14
        static let cardShadowY: CGFloat = 4
        static let chipHeight: CGFloat = 32
        // 676 UI refinement: one icon tile, badge inset, section tick,
        // pressed opacity and two-layer card shadow, named once.
        static let iconTile: CGFloat = 44
        static let badgePaddingH: CGFloat = 10
        static let badgePaddingV: CGFloat = 5
        static let sectionTickWidth: CGFloat = 4
        static let sectionTickHeight: CGFloat = 18
        static let pressedOpacity: Double = 0.92
        // 699 UI: disabled dimming named once — radar vertex
        // was bare 0.55 at zero count; press rows had no
        // disabled state at all (date candidates at cap).
        static let disabledOpacity: Double = 0.55
        static let cardShadowOpacityLight: Double = 0.07
        static let cardShadowOpacityDark: Double = 0.32
        static let contactShadowRadius: CGFloat = 2
        static let contactShadowY: CGFloat = 1
        // 687 UI: form field metrics named once — height meets the
        // 44pt hit target, radius matches innerRadius, focus stroke
        // is exactly twice the hairline.
        static let fieldMinHeight: CGFloat = 44
        static let fieldRadius: CGFloat = 14
        static let fieldFocusWidth: CGFloat = 1.4
        // 688 UI: native list row height named once — 52 matches
        // buttonHeight, clears the 44 icon tile plus row breathing.
        static let listRowMinHeight: CGFloat = 52
        // 689 UI: chart metrics named once — one bar height/radius/
        // track for wuxing, shishen and accuracy bars (accuracy was
        // 8pt on an elevated track, the rest 10pt on line 0.45);
        // value/state columns match the wuxing row layout math.
        static let chartBarHeight: CGFloat = 10
        static let chartBarRadius: CGFloat = 5
        static let chartBarMinFill: CGFloat = 4
        static let chartTrackWidth: CGFloat = 160
        static let chartTrackOpacity: Double = 0.45
        static let chartNameTile: CGFloat = 24
        static let chartNameRadius: CGFloat = 6
        static let chartValueWidth: CGFloat = 38
        static let chartStateWidth: CGFloat = 36
        static let chartStatePaddingH: CGFloat = 6
        static let chartStatePaddingV: CGFloat = 2
        // 690 UI: search/filter metrics named once — search bar
        // soft shadow and filter count dimming were bare literals
        // in KySearchBar/KyFilterBar.
        static let searchShadowRadius: CGFloat = 6
        static let searchShadowY: CGFloat = 2
        static let searchShadowOpacity: Double = 0.04
        static let filterCountOpacity: Double = 0.85
        // 691 UI: share/export metrics named once — row and
        // toolbar share icons were bare 16, poster share labels
        // pad by rowGap; named so every share surface matches.
        static let shareIconSize: CGFloat = 16
        static let shareButtonPaddingV: CGFloat = 12
        // 692 UI: date/time metrics named once — calendar cell
        // 38x radius 8, month nav disc 28, today ring 1.2, lunar
        // label 9, shichen/reverse cells gap+pad 6; bare literals
        // were repeated across Almanac/Bazi date surfaces.
        static let calendarStackGap: CGFloat = 10
        static let calendarCellHeight: CGFloat = 38
        static let calendarCellRadius: CGFloat = 8
        static let calendarNavSize: CGFloat = 28
        static let calendarTodayWidth: CGFloat = 1.2
        static let calendarLunarSize: CGFloat = 9
        static let dateChipPaddingH: CGFloat = 9
        static let dateChipOpacity: Double = 0.12
        static let datePickerTitleGap: CGFloat = 6
        static let timeCellGap: CGFloat = 6
        static let timeCellPaddingV: CGFloat = 6
        static let timeCurrentOpacity: Double = 0.14
        // 693 UI: control/feedback metrics named once —
        // segmented gender/density widths were bare 156/116,
        // toolbar icon group gap bare 14, KyBadge fill/stroke
        // opacities bare 0.13/0.42.
        static let segmentedGenderWidth: CGFloat = 156
        static let segmentedDensityWidth: CGFloat = 116
        static let toolbarGroupGap: CGFloat = 14
        static let badgeFillOpacity: Double = 0.13
        static let badgeStrokeOpacity: Double = 0.42
        // 694 UI: icon/symbol metrics named once — tile glyph
        // was bare 16 semibold in seven rows (share keeps its
        // own name), compact tile bare 34, lead column bare 28,
        // icon+text gaps bare 6/3, hub row gap bare 10.
        static let iconGlyphSize: CGFloat = 16
        static let iconTileCompact: CGFloat = 34
        static let iconLeadWidth: CGFloat = 28
        static let iconTextGap: CGFloat = 6
        static let iconTextGapTight: CGFloat = 3
        static let iconRowGap: CGFloat = 10
        // 695 UI: milestone audit residuals named once — tint
        // fills were bare 0.13 in sixteen icon/chip backgrounds
        // (KyBadge keeps badgeFillOpacity), single-line shrink
        // floor bare 0.85 in nineteen rows, qimen glossary term
        // column bare 52 in three disclosure groups.
        static let tintFillOpacity: Double = 0.13
        static let minimumScaleFactor: CGFloat = 0.85
        static let glossaryTermWidth: CGFloat = 52
        // 705 UI: milestone audit residuals named once — tinted
        // hairline card strokes were bare 0.28 in ten places,
        // compact tile/poster-cell radius bare 10 in twenty-five.
        static let cardStrokeOpacity: Double = 0.28
        static let compactRadius: CGFloat = 10
        // 696 UI: dark-surface and motion residuals named once —
        // card paper sheen / contact shadow and secondary-button
        // shadow were bare light/dark opacity pairs, primary
        // sheen stroke and action shadow bare, tool-row second
        // shadow bare 0.06 (first reuses the contact light value
        // in both schemes, as before), ghost pressed opacity
        // bare 0.7, entrance rise bare 10. All equal values;
        // no colour or token value changed.
        static let paperSheenOpacityLight: Double = 0.35
        static let paperSheenOpacityDark: Double = 0.05
        static let contactShadowOpacityLight: Double = 0.04
        static let contactShadowOpacityDark: Double = 0.18
        static let secondaryShadowOpacityLight: Double = 0.05
        static let secondaryShadowOpacityDark: Double = 0.20
        static let primarySheenStrokeOpacity: Double = 0.18
        static let primaryShadowOpacity: Double = 0.22
        static let primaryShadowRadius: CGFloat = 10
        static let toolRowShadowOpacity: Double = 0.06
        static let ghostPressedOpacity: Double = 0.7
        static let entranceRise: CGFloat = 10
        static let chartRowGap: CGFloat = 9
        static let chartColumnGap: CGFloat = 10
        static let chartAxisGap: CGFloat = 3
        static let legendDotSize: CGFloat = 7
        static let radarGridWidth: CGFloat = 0.5
        static let radarDataWidth: CGFloat = 1.2
        static let radarFillOpacity: Double = 0.18
        static let radarVertexCompact: CGFloat = 40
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
        // 686 UI: reading line-spacing ladder named once — body 5,
        // callout 3, caption 2.5, footnote/note 2. Long-form surfaces
        // (interpret/classics/learning/ask/annual/report) share it.
        static let bodyLineSpacing: CGFloat = 5
        static let calloutLineSpacing: CGFloat = 3
        static let captionLineSpacing: CGFloat = 2.5
        static let noteLineSpacing: CGFloat = 2
        // 688 UI: row trailing chevron and native list section
        // header named once — chevron matches the generic row
        // (footnote semibold), header is the caption eyebrow.
        static let rowChevron = Font.footnote.weight(.semibold)
        static let listSectionHeader = Font.caption.weight(.semibold)
        // 689 UI: chart footnote (counting method / axis order /
        // normalization note under a chart) named once.
        static let chartFootnote = Font.caption2
        // 691 UI: share/save feedback and hint line under the
        // poster buttons named once (was bare .caption).
        static let shareFeedback = Font.caption
        // 692 UI: date/time footnote (shichen drawer and qimen
        // time notes) named once (was bare .caption2).
        static let dateNote = Font.caption2
        // 694 UI: icon/symbol type named once — tile glyph
        // body semibold, empty-state icon title2 medium,
        // nav-disc chevron caption semibold (discs were
        // caption regular / body default across three pages).
        static let iconTileGlyph = Font.body.weight(.semibold)
        static let emptyStateIcon = Font.title2.weight(.medium)
        static let navChevron = Font.caption.weight(.semibold)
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
        static let follow = Animation.spring(response: 0.209, dampingFraction: 0.833)
        /// 696 UI: stagger step/cap named once (was bare
        /// 0.04/0.24 in staggerDelay; equal values).
        static let staggerStep: Double = 0.04
        static let staggerCap: Double = 0.24
        /// Card entrance delay (pure): 40ms steps, capped at 240ms;
        /// Reduce Motion removes the stagger entirely.
        static func staggerDelay(index: Int, reduceMotion: Bool) -> Double {
            guard !reduceMotion, index > 0 else { return 0 }
            return min(Double(index) * staggerStep, staggerCap)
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
                // 676: faint top paper sheen, clipped to the card shape;
                // decorative only, never over text contrast budget.
                RoundedRectangle(cornerRadius: KanyuV6.Metric.cardRadius, style: .continuous)
                    .fill(LinearGradient(
                        colors: [.white.opacity(scheme == .dark ? KanyuV6.Metric.paperSheenOpacityDark : KanyuV6.Metric.paperSheenOpacityLight),
                                 .white.opacity(0)],
                        startPoint: .top, endPoint: .center))
                    .allowsHitTesting(false)
            }
            .overlay {
                RoundedRectangle(cornerRadius: KanyuV6.Metric.cardRadius, style: .continuous)
                    .strokeBorder(contrast == .increased ? theme.foreground : theme.rule,
                                  lineWidth: contrast == .increased ? 1.4 : KanyuV6.Metric.hairline)
                    .allowsHitTesting(false)
            }
            .shadow(color: .black.opacity(scheme == .dark ? KanyuV6.Metric.contactShadowOpacityDark : KanyuV6.Metric.contactShadowOpacityLight),
                    radius: KanyuV6.Metric.contactShadowRadius,
                    y: KanyuV6.Metric.contactShadowY)
            .shadow(color: .black.opacity(scheme == .dark
                        ? KanyuV6.Metric.cardShadowOpacityDark
                        : KanyuV6.Metric.cardShadowOpacityLight),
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
            .padding(.horizontal, KanyuV6.Metric.spaceM).padding(.vertical, 14)
            .frame(maxWidth: .infinity, minHeight: KanyuV6.Metric.buttonHeight)
            .foregroundStyle(enabled ? theme.actionForeground : theme.secondary)
            .background {
                RoundedRectangle(cornerRadius: KanyuV6.Metric.buttonRadius, style: .continuous)
                    .fill(LinearGradient(colors: enabled ? [theme.actionHighlight, theme.action] : [theme.rule, theme.rule],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                    .overlay {
                        RoundedRectangle(cornerRadius: KanyuV6.Metric.buttonRadius, style: .continuous)
                            .strokeBorder(.white.opacity(enabled ? KanyuV6.Metric.primarySheenStrokeOpacity : 0),
                                          lineWidth: KanyuV6.Metric.hairline)
                            .allowsHitTesting(false)
                    }
            }
            .shadow(color: theme.action.opacity(enabled ? KanyuV6.Metric.primaryShadowOpacity : 0),
                    radius: KanyuV6.Metric.primaryShadowRadius,
                    y: KanyuV6.Metric.cardShadowY)
            .scaleEffect(configuration.isPressed && !reduceMotion ? KanyuV6.Metric.pressScale : 1)
            .opacity(configuration.isPressed ? KanyuV6.Metric.pressedOpacity : 1)
            .animation(reduceMotion ? nil : KanyuV6.Motion.press, value: configuration.isPressed)
    }
}

/// Only for a floating control layer. Do not apply to scrolling content cards or exports.
struct KanyuV6FloatingSurface: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    @ViewBuilder func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: KanyuV6.Metric.cardRadius, style: .continuous)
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
                            .fill(theme.action.opacity(
                                configuration.isPressed ? 0.08 : 0))
                            .allowsHitTesting(false)
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: KanyuV6.Metric.buttonRadius,
                                         style: .continuous)
                            .strokeBorder(theme.rule,
                                          lineWidth: KanyuV6.Metric.hairline)
                    }
            }
            .scaleEffect(configuration.isPressed && !reduceMotion
                         ? KanyuV6.Metric.pressScale : 1)
            .shadow(color: .black.opacity(scheme == .dark ? KanyuV6.Metric.secondaryShadowOpacityDark : KanyuV6.Metric.secondaryShadowOpacityLight),
                    radius: 6, y: 2)
            .opacity(configuration.isPressed ? KanyuV6.Metric.pressedOpacity : 1)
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
            .background(theme.action.opacity(configuration.isPressed ? 0.10 : 0),
                        in: Capsule())
            .scaleEffect(configuration.isPressed && !reduceMotion
                         ? KanyuV6.Metric.pressScale : 1)
            .opacity(configuration.isPressed ? KanyuV6.Metric.ghostPressedOpacity : 1)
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
        Text(text.scriptConverted)
            .font(KanyuV6.Typography.badge)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, KanyuV6.Metric.badgePaddingH)
            .padding(.vertical, KanyuV6.Metric.badgePaddingV)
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
        HStack(alignment: .center, spacing: KanyuV6.Metric.spaceS) {
            Capsule()
                .fill(theme.ornament)
                .frame(width: KanyuV6.Metric.sectionTickWidth,
                       height: KanyuV6.Metric.sectionTickHeight)
                .accessibilityHidden(true)
            Text(title.scriptConverted).font(KanyuV6.Typography.sectionTitle)
                .foregroundStyle(theme.foreground)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Rectangle()
                .fill(theme.rule)
                .frame(height: KanyuV6.Metric.hairline)
                .accessibilityHidden(true)
            if let trailing {
                Text(trailing.scriptConverted).font(KanyuV6.Typography.caption)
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
        VStack(alignment: .leading, spacing: KanyuV6.Metric.rowGap) {
            Image(systemName: symbol)
                .font(KanyuV6.Typography.emptyStateIcon)
                .foregroundStyle(theme.action)
                .frame(width: KanyuV6.Metric.iconTile,
                       height: KanyuV6.Metric.iconTile)
                .background(theme.elevated,
                            in: RoundedRectangle(
                                cornerRadius: KanyuV6.Metric.innerRadius,
                                style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: KanyuV6.Metric.innerRadius,
                                     style: .continuous)
                        .strokeBorder(theme.rule,
                                      lineWidth: KanyuV6.Metric.hairline)
                        .allowsHitTesting(false)
                }
                .accessibilityHidden(true)
            Text(title.scriptConverted).font(KanyuV6.Typography.rowTitle)
                .foregroundStyle(theme.foreground)
                .fixedSize(horizontal: false, vertical: true)
            Text(message.scriptConverted).font(KanyuV6.Typography.rowDetail)
                .foregroundStyle(theme.secondary)
                .lineSpacing(KanyuV6.Typography.calloutLineSpacing)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// Hairline divider on the theme rule color.
struct KanyuV6Divider: View {
    var leadingInset: CGFloat = 0
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        Rectangle()
            .fill(KanyuV6.Theme.resolved(scheme).rule)
            .frame(height: KanyuV6.Metric.hairline)
            .padding(.leading, leadingInset)
            .accessibilityHidden(true)
    }
}

/// Card entrance: fade + entranceRise rise, staggered by index.
/// Reduce Motion shows content immediately, no offset.
struct KanyuV6Stagger: ViewModifier {
    let index: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false
    func body(content: Content) -> some View {
        content
            .opacity(appeared || reduceMotion ? 1 : 0)
            .offset(y: appeared || reduceMotion ? 0 : KanyuV6.Metric.entranceRise)
            .onAppear {
                guard !appeared else { return }
                if reduceMotion { appeared = true; return }
                withAnimation(KanyuV6.Motion.soft.delay(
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
