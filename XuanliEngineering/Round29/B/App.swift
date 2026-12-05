import SwiftUI
@main struct XL29IconApp:App {
    @State private var page:XL14Page = .home
    var body:some Scene {WindowGroup {XL14Shell(selection:$page){p in Text(p.label)}}}
}
