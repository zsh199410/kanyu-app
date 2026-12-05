import SwiftUI
import UIKit

public enum XL14Page: String, CaseIterable, Identifiable {
    case home, bazi, ziwei, qimen, fengshui
    public var id: String { rawValue }
    public var label: String { switch self { case .home: return "首页"; case .bazi: return "八字"; case .ziwei: return "紫微"; case .qimen: return "奇门"; case .fengshui: return "堪舆" } }
    public var icon: String { switch self { case .home: return "house"; case .bazi: return "book.closed"; case .ziwei: return "sparkles"; case .qimen: return "square.grid.3x3"; case .fengshui: return "location.north.line" } }
    public var dark: Bool { self == .ziwei || self == .qimen }
    public var base: Color { switch self { case .ziwei: return Color(red: 0.10, green: 0.06, blue: 0.20); case .qimen: return Color(red: 0.16, green: 0.095, blue: 0.05); default: return Color(red: 0.97, green: 0.93, blue: 0.84) } }
    public var ink: Color { dark ? Color(red: 0.99, green: 0.94, blue: 0.79) : Color(red: 0.15, green: 0.20, blue: 0.15) }
    public var accent: Color { dark ? XL14Palette.gold : XL14Palette.jade }
}
public enum XL14Palette {
    // Provisional tokens: match against locked reference on real device before acceptance.
    public static let gold = Color(red: 0.80, green: 0.62, blue: 0.33)
    public static let jade = Color(red: 0.12, green: 0.32, blue: 0.25)
    public static let ivory = Color(red: 1, green: 0.96, blue: 0.85)
    public static let red = Color(red: 0.57, green: 0.15, blue: 0.12)
}
public enum XL14Feedback {
    @MainActor public static func select(_ enabled: Bool) { if enabled { UISelectionFeedbackGenerator().selectionChanged() } }
}
public struct XL14Glass<Content: View>: View {
    let page: XL14Page; let content: Content; let radius: CGFloat
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    public init(page: XL14Page, radius: CGFloat = 18, @ViewBuilder content: () -> Content) { self.page = page; self.radius = radius; self.content = content() }
    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content.padding(12).foregroundStyle(page.ink)
            .background { if reduceTransparency { shape.fill(page.base) } else { shape.fill(.ultraThinMaterial).overlay { shape.fill(page.base.opacity(page.dark ? 0.77 : 0.48)) } } }
            .overlay { shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.65), XL14Palette.gold.opacity(0.82), .white.opacity(0.15)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1).allowsHitTesting(false) }
            .shadow(color: .black.opacity(page.dark ? 0.30 : 0.11), radius: 8, x: 0, y: 4)
    }
}
public struct XL14Action: View {
    let title: String; let symbol: String; let page: XL14Page; let selected: Bool; let loading: Bool; let enabled: Bool; let haptics: Bool; let action: () -> Void
    public init(_ title: String, symbol: String, page: XL14Page, selected: Bool = false, loading: Bool = false, enabled: Bool = true, haptics: Bool = true, action: @escaping () -> Void) { self.title = title; self.symbol = symbol; self.page = page; self.selected = selected; self.loading = loading; self.enabled = enabled; self.haptics = haptics; self.action = action }
    public var body: some View {
        Button { XL14Feedback.select(haptics); action() } label: {
            HStack(spacing: 7) { if loading { ProgressView().tint(selected ? page.base : page.ink) } else { Image(systemName: symbol) }; Text(title).fixedSize(horizontal: false, vertical: true) }.font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity, minHeight: 44)
        }.buttonStyle(XL14ActionStyle(page: page, selected: selected)).disabled(!enabled || loading)
            .accessibilityAddTraits(selected ? .isSelected : []).accessibilityValue(loading ? "处理中" : "")
    }
}
public struct XL14ActionStyle: ButtonStyle {
    let page: XL14Page; let selected: Bool
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    public func makeBody(configuration: Configuration) -> some View {
        configuration.label.padding(.horizontal, 8).padding(.vertical, 3).foregroundStyle(selected ? (page.dark ? page.base : XL14Palette.ivory) : page.ink)
            .background { Capsule().fill(LinearGradient(colors: selected ? [page.accent.opacity(0.85), page.accent] : [page.base.opacity(0.85), page.base], startPoint: .top, endPoint: .bottom)) }
            .overlay { Capsule().strokeBorder(XL14Palette.gold, lineWidth: selected ? 1.5 : 0.8) }
            .opacity(enabled ? (configuration.isPressed ? 0.76 : 1) : 0.45)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.98 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
public struct XL14Background: View {
    let page: XL14Page; let far: String?; let middle: String?; let near: String?
    public init(page: XL14Page, far: String? = nil, middle: String? = nil, near: String? = nil) { self.page = page; self.far = far; self.middle = middle; self.near = near }
    public var body: some View {
        GeometryReader { g in ZStack { page.base; if let far { Image(far).resizable().scaledToFill().frame(width: g.size.width, height: g.size.height).clipped() }; if let middle { Image(middle).resizable().scaledToFit().frame(width: g.size.width, height: g.size.height, alignment: .top) }; if let near { Image(near).resizable().scaledToFit().frame(width: g.size.width, height: g.size.height, alignment: .bottom) } }.clipped() }.accessibilityHidden(true).allowsHitTesting(false).ignoresSafeArea()
    }
}
public struct XL14Brand: View {
    let logo: String; let title: String
    public init(logo: String, title: String = "玄理阁") { self.logo = logo; self.title = title }
    public var body: some View { HStack(spacing: 10) { Image(logo).resizable().scaledToFit().frame(width: 48, height: 48).accessibilityHidden(true); Text(title).font(.system(.title, design: .serif).weight(.bold)) }.accessibilityElement(children: .combine) }
}
public struct XL14Field: View {
    let title: String; let hint: String; @Binding var value: String; let page: XL14Page
    public init(_ title: String, hint: String, value: Binding<String>, page: XL14Page) { self.title = title; self.hint = hint; self._value = value; self.page = page }
    public var body: some View { VStack(alignment: .leading, spacing: 5) { Text(title).font(.subheadline.weight(.semibold)); TextField(hint, text: $value).textFieldStyle(.roundedBorder).frame(minHeight: 44).accessibilityLabel(title) }.foregroundStyle(page.ink) }
}
public struct XL14Notice: View {
    let title: String; let message: String; let icon: String; let page: XL14Page; let retry: (() -> Void)?
    public init(title: String, message: String, icon: String, page: XL14Page, retry: (() -> Void)? = nil) { self.title = title; self.message = message; self.icon = icon; self.page = page; self.retry = retry }
    public var body: some View { XL14Glass(page: page) { VStack(spacing: 8) { Image(systemName: icon).font(.title2).accessibilityHidden(true); Text(title).font(.headline); Text(message).font(.subheadline).multilineTextAlignment(.center); if let retry { XL14Action("重试", symbol: "arrow.clockwise", page: page, action: retry) } }.frame(maxWidth: .infinity) } }
}

// Round 29 A: named typography roles; no page adoption before screenshot review.
public enum XL14Typography: String, CaseIterable {
    case title, body, numeric
    public var postScriptName: String {
        switch self {
        case .title, .numeric: return "NotoSerifCJKsc-SemiBold"
        case .body: return "NotoSerifCJKsc-Regular"
        }
    }
    public var pointSize: CGFloat {
        switch self { case .title: return 26; case .body: return 16; case .numeric: return 22 }
    }
    public var textStyle: Font.TextStyle {
        switch self { case .title: return .title2; case .body: return .body; case .numeric: return .title2 }
    }
    public var font: Font {
        let value = Font.custom(postScriptName, size: pointSize, relativeTo: textStyle)
        return self == .numeric ? value.monospacedDigit() : value
    }
    @MainActor public var available: Bool {
        UIFont(name: postScriptName, size: pointSize)?.fontName == postScriptName
    }
}
