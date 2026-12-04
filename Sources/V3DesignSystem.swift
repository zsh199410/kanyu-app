import SwiftUI

/// V3 module identities and shared presentation palette. Formal poster styles remain independent.
enum V3Module: String, CaseIterable, Identifiable {
    case home, bazi, ziwei, qimen, fengshui
    var id: String { rawValue }
    var title: String { switch self { case .home: return "合参"; case .bazi: return "八字"; case .ziwei: return "紫微"; case .qimen: return "奇门"; case .fengshui: return "堪舆" } }
    var heading: String { switch self { case .home: return "三术合参"; case .bazi: return "八字排盘"; case .ziwei: return "紫微斗数"; case .qimen: return "奇门遁甲"; case .fengshui: return "堪舆风水" } }
    // One official theme; page colors are fixed identities, not selectable themes.
    private var palette: V5Palette { V5Theme.song.palette }
    var dark: Bool { self == .ziwei || self == .qimen }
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
    var headerArt: String? { switch self { case .home: return "lv_pro_HeaderHomeLandscape"; case .bazi: return "lv_gemini_bazi_song_shanshui_banner"; case .ziwei: return "lv_pro_ZiweiCosmicPavilion"; case .qimen: return "lv_gemini_qimen_header_banner"; case .fengshui: return "lv_pro_HeaderFengshuiBamboo" } }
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
            .background { V3GildedSurface(module: module, radius: 12, ornate: true).allowsHitTesting(false).accessibilityHidden(true) }
            .shadow(color: reduceTransparency ? .clear : module.gold.opacity(module.dark ? 0.07 : 0.12), radius: 3, y: 2)
    }
}
struct V3Page<Content: View>: View {
    let module: V3Module
    var scrollID: String? = nil
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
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
                if !reduceTransparency && contrast != .increased {
                    if let name = module.pageArt {
                        GeometryReader { geometry in
                            V3Art(name: name, fill: true)
                                .frame(width: geometry.size.width, height: geometry.size.height)
                                .clipped()
                                .opacity(module.dark ? 0.65 : 0.18)
                        }.accessibilityHidden(true)
                    }

                }
            }.ignoresSafeArea()
        }
        .foregroundStyle(module.ink).tint(module.ink)
        .environment(\.v3Module, module)
        .environment(\.colorScheme, module.dark ? .dark : .light)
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
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    private var showArt: Bool { !typeSize.isAccessibilitySize && !reduceTransparency && contrast != .increased }
    var body: some View {
        VStack(spacing: 5) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 7) { brandTitle; if module == .home { proSeal } }
                VStack(spacing: 4) { brandTitle; if module == .home { proSeal } }
            }
            Text(subtitle)
                .font(V5Typography.song(.caption))
                .multilineTextAlignment(.center)
            if !showArt {
                V3GoldRule(color: module.gold).accessibilityHidden(true)
            } else {
                V3Art(name: "O09_gold_diamond_rule")
                    .frame(maxWidth: .infinity).frame(height: 10)
                    .accessibilityHidden(true)

            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, minHeight: module == .home ? 84 : 88)
        .background {
            if showArt, let name = module.headerArt {
                GeometryReader { geo in
                    ZStack {
                        module.paper
                        V3Art(name: name, fill: true)
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                        module.paper.opacity(module.dark ? 0.20 : 0.12)
                    }
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()
                }
                .allowsHitTesting(false).accessibilityHidden(true)
            }
        }
        .overlay {
            if showArt {
                GeometryReader { geometry in
                    V3Art(name: "O01_gilded_frame", stretch: true)
                        .frame(width: geometry.size.width, height: geometry.size.height)
                        .clipped().opacity(0.55)
                }.allowsHitTesting(false).accessibilityHidden(true)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .foregroundStyle(module.ink)
    }
    private var subtitle: String {
        switch module {
        case .home, .bazi: return "八字 · 紫微 · 奇门 · 堪舆 · 合参解读"
        case .ziwei: return "十二宫 · 四化 · 岁运"
        case .qimen: return "时局推演 · 排吉布局 · 运筹决策"
        case .fengshui: return "居住环境 · 空间规划 · 方位分析 · 优化建议"
        }
    }
    private var brandTitle: some View {
        HStack(spacing: 6) {
            if module == .home && showArt { AppLogoView(size: 26).accessibilityHidden(true) }
            Text(module.heading).font(V5Typography.song(module == .home ? .title : .largeTitle, emphasis: true))
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
        }
    }
    private var proSeal: some View {
        Text("5.0 Pro").font(.system(.caption, design: .serif).weight(.semibold))
            .foregroundStyle(Color.white)
            .padding(.horizontal, 9).padding(.vertical, 4)
            .background {
                Capsule().fill(Color(rgb: 0x982F26))
                if showArt {
                    GeometryReader { geometry in
                        V3Art(name: "R16_pro_badge_outline", stretch: true)
                            .frame(width: geometry.size.width, height: geometry.size.height)
                            .clipped()
                    }
                }
            }
    }
}
/// Only independently reviewed art IDs are accepted, never a locked reference image.
struct V3Art: View {
    let name: String
    var fill = false
    var stretch = false
    @State private var loaded: (name: String, image: UIImage)?
    var body: some View {
        // A real host exists even before the asynchronous decode completes.
        // An empty conditional Group can lose its task/view identity.
        ZStack {
            if let loaded, loaded.name == name {
                renderedImage(loaded.image)
                    .onAppear {
                        #if DEBUG
                        if ProcessInfo.processInfo.arguments.contains("-v3ArtDiagnostics") {
                            let renderedName = name
                            Task { @MainActor in V3ArtRenderProbe.shared.mark(renderedName) }
                        }
                        #endif
                    }
            } else {
                Color.clear
            }
        }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .task(id: name) {
                let selected = name
                guard let decoded = await V3ArtCache.shared.image(named: selected),
                      !Task.isCancelled else { return }
                loaded = (selected, decoded)
            }
    }
    @ViewBuilder private func renderedImage(_ image: UIImage) -> some View {
        if stretch { Image(uiImage: image).resizable() }
        else if fill { Image(uiImage: image).resizable().scaledToFill() }
        else { Image(uiImage: image).resizable().scaledToFit() }
    }
}

#if DEBUG
/// Diagnostic-only readiness signal emitted by the real Image branch, not a timer.
@MainActor final class V3ArtRenderProbe: ObservableObject {
    static let shared = V3ArtRenderProbe()
    @Published private(set) var rendered: Set<String> = []
    func mark(_ name: String) {
        guard name.hasPrefix("lv_pro_"), !rendered.contains(name) else { return }
        rendered.insert(name)
    }
}
struct V3ArtProbeBadge: View {
    @ObservedObject private var probe = V3ArtRenderProbe.shared
    var body: some View {
        Text("Art diagnostic")
            .font(.system(size: 8))
            .padding(2)
            .background(Color.white.opacity(0.9))
            .foregroundStyle(Color.black)
            .accessibilityIdentifier("v3.art.rendered")
            .accessibilityValue(probe.rendered.sorted().joined(separator: ","))
            .allowsHitTesting(false)
    }
}
#endif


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
