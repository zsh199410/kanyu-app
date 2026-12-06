import SwiftUI

// Caller owns each page's NavigationStack/path. All five views are constructed by caller.
// No placeholder chart or fake model response is supplied by this shell.
public struct XL14Shell<Content: View>: View {
    @Binding var selection: XL14Page
    let haptics: Bool; let content: (XL14Page) -> Content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    public init(selection: Binding<XL14Page>, haptics: Bool = true, @ViewBuilder content: @escaping (XL14Page) -> Content) { self._selection = selection; self.haptics = haptics; self.content = content }
    public var body: some View {
        TabView(selection: $selection) {
            ForEach(XL14Page.allCases) { page in content(page).tag(page).tabItem { Label(page.label, systemImage: page.icon) }.toolbar(.hidden, for: .tabBar) }
        }.safeAreaInset(edge: .bottom, spacing: 0) {
            XL14Glass(page: selection, radius: 26) {
                if typeSize.isAccessibilitySize { ScrollView(.horizontal, showsIndicators: false) { HStack(spacing: 10) { tabs } } } else { HStack(spacing: 4) { tabs } }
            }.padding(.horizontal, 10).padding(.vertical, 4)
        }
    }
    private var tabs: some View {
        ForEach(XL14Page.allCases) { page in
            Button {
                guard page != selection else { return }
                XL14Feedback.select(haptics)
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.18)) { selection = page }
            } label: {
                VStack(spacing: 3) { XL14NavigationIcon(page: page, selected: selection == page, chrome: selection); Text(page.label).font(.caption2).fixedSize() }
                    .frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityLabel(page.label).accessibilityAddTraits(selection == page ? .isSelected : [])
        }
    }
}

// Round29 B: actual SF Symbols state variants; archived custom icons remain unapproved.
public enum XL14NavigationSymbols {
    public static func name(_ page:XL14Page, selected:Bool) -> String {
        switch page {
        case .home: return selected ? "house.fill" : "house"
        case .bazi: return selected ? "book.closed.fill" : "book.closed"
        case .ziwei: return selected ? "star.circle.fill" : "star.circle"
        case .qimen: return selected ? "square.grid.3x3.fill" : "square.grid.3x3"
        case .fengshui: return selected ? "location.north.fill" : "location.north"
        }
    }
    public static func foreground(selected:Bool,chrome:XL14Page) -> Color {
        selected ? (chrome.dark ? chrome.base : XL14Palette.ivory) : chrome.ink
    }
}
public struct XL14NavigationIcon: View {
    let page:XL14Page; let selected:Bool; let chrome:XL14Page
    public init(page:XL14Page,selected:Bool,chrome:XL14Page) {self.page=page;self.selected=selected;self.chrome=chrome}
    public var body:some View {
        ZStack {
            Circle().fill(selected ? chrome.accent : chrome.base.opacity(0.45))
            Circle().strokeBorder(XL14Palette.gold.opacity(selected ? 0.92:0.35),lineWidth:selected ? 1.5:0.75)
            if selected {Circle().inset(by:3).strokeBorder(XL14Palette.gold.opacity(0.45),lineWidth:0.5)}
            Image(systemName:XL14NavigationSymbols.name(page,selected:selected))
                .font(.system(size:18,weight:selected ? .semibold:.regular))
                .foregroundStyle(XL14NavigationSymbols.foreground(selected:selected,chrome:chrome))
        }.frame(width:38,height:38)
            .accessibilityHidden(true)
    }
}
