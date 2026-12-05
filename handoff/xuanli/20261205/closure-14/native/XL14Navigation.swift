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
                VStack(spacing: 3) { Image(systemName: page.icon).font(.title3).frame(width: 38, height: 38).background { if selection == page { Circle().fill(selection.accent) } }.foregroundStyle(selection == page ? (selection.dark ? selection.base : XL14Palette.ivory) : selection.ink); Text(page.label).font(.caption2).fixedSize() }
                    .frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityLabel(page.label).accessibilityAddTraits(selection == page ? .isSelected : [])
        }
    }
}
