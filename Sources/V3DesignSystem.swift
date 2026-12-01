import SwiftUI

/// V3 module identities and shared presentation palette. Formal poster styles remain independent.
enum V3Module: String, CaseIterable, Identifiable {
    case home, bazi, ziwei, qimen, fengshui
    var id: String { rawValue }
    var title: String { switch self { case .home: return "合参"; case .bazi: return "八字"; case .ziwei: return "紫微"; case .qimen: return "奇门"; case .fengshui: return "堪舆" } }
    var heading: String { switch self { case .home: return "三术合参"; case .bazi: return "八字排盘"; case .ziwei: return "紫微斗数"; case .qimen: return "奇门遁甲"; case .fengshui: return "堪舆风水" } }
    // The persisted four-theme selection is the single palette authority.
    // Reading the observable store during view evaluation invalidates theme consumers.
    private var palette: V5Palette { V5ThemeStore.shared.theme.palette }
    // Module identity remains recognizable in every selected theme. The
    // selected theme still supplies accents and the remaining light surfaces.
    var dark: Bool { self == .ziwei || self == .qimen || palette.isDark }
    var paper: Color {
        switch self {
        case .ziwei: return Color(rgb: 0x100D30)
        case .qimen: return Color(rgb: 0x241B16)
        default: return V5Palette.color(palette.paper)
        }
    }
    var ink: Color {
        switch self {
        case .ziwei: return Color(rgb: 0xF3E5C9)
        case .qimen: return Color(rgb: 0xF2DFBC)
        default: return V5Palette.color(palette.ink)
        }
    }
    var gold: Color {
        switch self {
        case .ziwei: return Color(rgb: 0xD9B56C)
        case .qimen: return Color(rgb: 0xC9A36D)
        default: return V5Palette.color(palette.ornament)
        }
    }
    var surface: Color {
        switch self {
        case .ziwei: return Color(rgb: 0x272048)
        case .qimen: return Color(rgb: 0x3A2A21)
        default: return V5Palette.color(palette.surface)
        }
    }
    var pageArt: String? {
        switch self {
        case .home: return "lv_gemini_shared_paper"
        case .bazi: return "lv_gemini_bazi_ancient_book_bg"
        case .ziwei: return "lv_gemini_ziwei_starry_page_bg"
        case .qimen: return "lv_gemini_qimen_dark_bronze_bg"
        case .fengshui: return "lv_gemini_fengshui_page_bg"
        }
    }
    var headerArt: String? { switch self { case .home: return "lv_gemini_home_header_bg"; case .bazi: return "lv_gemini_bazi_song_shanshui_banner"; case .ziwei: return "lv_gemini_ziwei_armillary_header"; case .qimen: return "lv_gemini_qimen_header_banner"; case .fengshui: return "lv_gemini_fengshui_header_banner" } }
    static func forScreen(_ screen: String) -> V3Module { V3Module(rawValue: screen) ?? .home }
}
private struct V3ModuleKey: EnvironmentKey { static let defaultValue = V3Module.home }
extension EnvironmentValues { var v3Module: V3Module { get { self[V3ModuleKey.self] } set { self[V3ModuleKey.self] = newValue } } }

struct V3Panel<Content: View>: View {
    @Environment(\.v3Module) private var module
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    @ViewBuilder let content: () -> Content
    var body: some View {
        content().padding(9).frame(maxWidth: .infinity, alignment: .leading)
            .background(module.surface, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(contrast == .increased ? module.ink : module.gold.opacity(0.45), lineWidth: contrast == .increased ? 1.4 : 0.6).allowsHitTesting(false))
            .shadow(color: reduceTransparency ? .clear : module.gold.opacity(module.dark ? 0.07 : 0.12), radius: 3, y: 2)
    }
}
struct V3Page<Content: View>: View {
    let module: V3Module
    var scrollID: String? = nil
    @ViewBuilder let content: () -> Content
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8, content: content)
                .padding(.horizontal, 10).padding(.bottom, 20)
        }
        .modifier(V3ScrollIdentity(identifier: scrollID))
        .background {
            ZStack {
                module.paper
                if let name = module.pageArt {
                    GeometryReader { geometry in
                        V3Art(name: name, fill: true)
                            .frame(width: geometry.size.width, height: geometry.size.height)
                            .clipped()
                            .opacity(module.dark ? 0.65 : 0.18)
                    }.accessibilityHidden(true)
                }
            }.ignoresSafeArea()
        }
        .foregroundStyle(module.ink).tint(module.ink)
        .environment(\.v3Module, module)
        .navigationBarTitleDisplayMode(.inline)
    }
}
struct V3Heading: View {
    let title: String
    var detail: String = ""
    @Environment(\.v3Module) private var module
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 7) {
            Capsule().fill(module.gold).frame(width: 3, height: 18).accessibilityHidden(true)
            Text(title).font(V5Typography.song(.title3, emphasis: true)).accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            if !detail.isEmpty { Text(detail).font(.caption2).foregroundStyle(module.ink.opacity(0.7)) }
        }.padding(.top, 4)
    }
}
struct V3Brand: View {
    let module: V3Module
    @Environment(\.dynamicTypeSize) private var typeSize
    var body: some View {
        if module == .home {
            homeBrand
        } else {
        VStack(spacing: 4) {
            Text(module.heading)
                .font(V5Typography.song(module == .home ? .title : .largeTitle, emphasis: true))
            Text(module == .home ? "八字 · 紫微 · 奇门 · 堪舆 · 合参解读" : "三术合参 · 传统文化参考")
                .font(.caption).tracking(1)
                .multilineTextAlignment(.center)
            if module == .home {
                Text("5.0 Pro")
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 18).padding(.vertical, 6)
                    .background {
                        if !typeSize.isAccessibilitySize {
                            V3Art(name: "lv_gemini_home_gold_pro_badge_bg").accessibilityHidden(true)
                        }
                    }
            }
        }
        .padding(.top, 10).padding(.bottom, 18).frame(maxWidth: .infinity, minHeight: 100)
        .background(alignment: .bottom) {
            if !typeSize.isAccessibilitySize, let name = module.headerArt {
                V3Art(name: name).opacity(module == .home ? 0.32 : module.dark ? 0.75 : 0.6).accessibilityHidden(true)
            }
        }
        .foregroundStyle(module.ink)
        }
    }
    private var homeBrand: some View {
        VStack(spacing: 5) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 7) { brandTitle; proSeal }
                VStack(spacing: 4) { brandTitle; proSeal }
            }
            Text("八字 · 紫微 · 奇门 · 堪舆 · 合参解读")
                .font(V5Typography.song(.caption))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, minHeight: 80)
        .padding(.vertical, 8)
        .background(alignment: .bottom) {
            if !typeSize.isAccessibilitySize {
                V3Art(name: "lv_gemini_home_header_bg")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .accessibilityHidden(true)
            }
        }
        .foregroundStyle(module.ink)
    }
    private var brandTitle: some View {
        Text("三术合参").font(V5Typography.song(.title, emphasis: true))
            .fixedSize(horizontal: true, vertical: false)
    }
    private var proSeal: some View {
        Text("5.0 Pro").font(.system(.caption, design: .serif).weight(.semibold))
            .foregroundStyle(Color.white)
            .padding(.horizontal, 9).padding(.vertical, 4)
            .background(Color(rgb: 0x982F26), in: Capsule())
    }
}
/// Only independently reviewed art IDs are accepted, never a locked reference image.
struct V3Art: View {
    let name: String
    var fill = false
    @State private var image: UIImage?
    var body: some View {
        Group {
            if let image {
                if fill { Image(uiImage: image).resizable().scaledToFill() }
                else { Image(uiImage: image).resizable().scaledToFit() }
            }
        }
            .task(id: name) {
                image = nil
                let selected = name
                let decoded = await V3ArtCache.shared.image(named: selected)
                guard !Task.isCancelled else { return }
                image = decoded
            }
    }
}


/// Identify the actual native scrolling surface, not a synthetic accessibility proxy.
private struct V3ScrollIdentity: ViewModifier {
    let identifier: String?
    @ViewBuilder func body(content: Content) -> some View {
        if let identifier {
            content.accessibilityIdentifier(identifier)
        } else {
            content
        }
    }
}


/// Use compact two-panel compositions at ordinary text sizes and preserve
/// full-width content when accessibility text or narrow geometry needs it.
struct V3VisualPair<Leading: View, Trailing: View>: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    var leadingRatio: CGFloat = 0.54
    @ViewBuilder let leading: () -> Leading
    @ViewBuilder let trailing: () -> Trailing
    var body: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 8) { leading(); trailing() }
        } else {
            V3PairedLayout(leadingRatio: leadingRatio) {
                leading().frame(maxWidth: .infinity, alignment: .topLeading)
                trailing().frame(maxWidth: .infinity, alignment: .topLeading)
            }
        }
    }
}


/// Allocate the same column proportions as the locked composition instead of
/// relying on HStack's intrinsic width negotiation. On very narrow surfaces,
/// reflow to one column so neither panel is cropped.
private struct V3PairedLayout: Layout {
    var leadingRatio: CGFloat
    private let gap: CGFloat = 7
    private func widths(_ width: CGFloat) -> (CGFloat, CGFloat) {
        let available = max(0, width - gap)
        let ratio = min(0.68, max(0.32, leadingRatio))
        return (available * ratio, available * (1 - ratio))
    }
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard subviews.count == 2 else { return .zero }
        let width = max(0, proposal.width ?? 360)
        if width < 310 {
            let p = ProposedViewSize(width: width, height: nil)
            return CGSize(width: width, height: subviews[0].sizeThatFits(p).height + gap + subviews[1].sizeThatFits(p).height)
        }
        let (a, b) = widths(width)
        let h1 = subviews[0].sizeThatFits(ProposedViewSize(width: a, height: nil)).height
        let h2 = subviews[1].sizeThatFits(ProposedViewSize(width: b, height: nil)).height
        return CGSize(width: width, height: max(h1, h2))
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 2 else { return }
        if bounds.width < 310 {
            let p = ProposedViewSize(width: bounds.width, height: nil)
            subviews[0].place(at: bounds.origin, anchor: .topLeading, proposal: p)
            let h = subviews[0].sizeThatFits(p).height
            subviews[1].place(at: CGPoint(x: bounds.minX, y: bounds.minY + h + gap), anchor: .topLeading, proposal: p)
        } else {
            let (a, b) = widths(bounds.width)
            subviews[0].place(at: bounds.origin, anchor: .topLeading, proposal: ProposedViewSize(width: a, height: nil))
            subviews[1].place(at: CGPoint(x: bounds.minX + a + gap, y: bounds.minY), anchor: .topLeading, proposal: ProposedViewSize(width: b, height: nil))
        }
    }
}
