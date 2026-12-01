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
    var dark: Bool { palette.isDark }
    var paper: Color { V5Palette.color(palette.paper) }
    var ink: Color { V5Palette.color(palette.ink) }
    var gold: Color { V5Palette.color(palette.ornament) }
    var surface: Color { V5Palette.color(palette.surface) }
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
        content().padding(12).frame(maxWidth: .infinity, alignment: .leading)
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
            VStack(alignment: .leading, spacing: 12, content: content)
                .padding(.horizontal, 14).padding(.bottom, 24)
        }
        .modifier(V3ScrollIdentity(identifier: scrollID))
        .background(module.paper.ignoresSafeArea())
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
    @State private var image: UIImage?
    var body: some View {
        Group { if let image { Image(uiImage: image).resizable().scaledToFit() } }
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
