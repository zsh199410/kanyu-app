import SwiftUI

/// Locked IDs are stable across visual revisions. Capability describes the actual
/// destination, independently of whether an entry has been exercised on device.
enum V3RouteRegistry {
    static let routes: [LockedRoute] = {
        guard let url = Bundle.main.url(forResource: "V3Routes", withExtension: "json"),
              let data = try? Data(contentsOf: url), let rows = try? JSONDecoder().decode([LockedRoute].self, from: data),
              rows.count == 186, Set(rows.map(\.id)).count == 186 else { return [] }
        return rows
    }()
    static func route(_ id: String) -> LockedRoute? { routes.first { $0.id == id } }
    static func entries(_ screen: String) -> [LockedRoute] { routes.filter { $0.screen == screen } }
    static let tools: [String: String] = ["tools.star":"astro", "tools.marriage":"synastry", "tools.finance":"wealth", "tools.reverse":"ganzhi", "tools.calendar":"zeji", "tools.classics":"classics", "tools.guide":"learning"]
    static func legacy(_ target: String) -> V5Route? {
        if let tool = tools[target] { return .tool(tool) }
        switch target {
        case "tools.all": return .tools
        case "tools.palm": return .palm
        case "profile", "profile.switch", "profile.edit", "profile.new", "profile.delete": return .profileCenter
        case "settings.appearance", "settings.dark", "reports.theme": return .appearance
        case "settings.update": return .updates
        case "settings.ai", "settings.privacy", "settings.data", "profile.backup", "profile.settings", "profile.privacy": return .settings
        case "history", "reports.history", "reports.detail", "reports.poster", "reports.pdf", "profile.reports", "profile.history": return .tool("reportcenter")
        case "bazi.full", "reading.general", "reading.professional", "reading.plain", "reading.basis": return .tool("interpret")
        case "reading.wealth": return .tool("wealth")
        case "reading.relation": return .tool("synastry")
        case "reading.calendar": return .tool("zeji")
        default: return nil
        }
    }
    @MainActor static func open(_ id: String, router: V5Router) {
        guard let entry = route(id) else { return }
        if let index = ["home", "bazi", "ziwei", "qimen", "fengshui"].firstIndex(of: entry.target) {
            router.tab = index; return
        }
        if let live = legacy(entry.target) { router.open(live) }
        else { router.open(.locked(id)) }
    }
}
struct V3RouteButton<Label: View>: View {
    let id: String
    @ViewBuilder let label: () -> Label
    @EnvironmentObject private var router: V5Router
    var body: some View {
        Button { V3RouteRegistry.open(id, router: router) } label: { label().frame(minHeight: 48).contentShape(Rectangle()) }
            .buttonStyle(.plain).accessibilityIdentifier("locked." + id)
    }
}
struct V3RouteDirectory: View {
    var screen: String? = nil
    @State private var query = ""
    private var entries: [LockedRoute] {
        V3RouteRegistry.routes.filter { (screen == nil || $0.screen == screen) && (query.isEmpty || $0.label.localizedCaseInsensitiveContains(query) || $0.id.localizedCaseInsensitiveContains(query)) }
    }
    var body: some View {
        V3Page(module: .home) {
            Text("功能入口").font(V5Typography.song(.title, emphasis: true))
            Text("入口与实际能力分别验收。标记“待接入”的页面不会生成虚构结果。").font(.footnote)
            if V3RouteRegistry.routes.isEmpty { ContentUnavailableView("入口清单读取失败", systemImage: "exclamationmark.triangle", description: Text("请保留当前数据并联系维护者。")) }
            ForEach(entries) { route in
                V3RouteButton(id: route.id) {
                    V3Panel { HStack { VStack(alignment: .leading) { Text(route.label); Text(route.id).font(.caption2).foregroundStyle(.secondary) }; Spacer(); Text(V3RouteRegistry.legacy(route.target) == nil ? "待验证" : "已有功能").font(.caption2); Image(systemName: "chevron.right") } }
                }
            }
        }.searchable(text: $query, prompt: "搜索功能或入口编号").navigationTitle("全部入口")
    }
}
struct V3LockedDestination: View {
    let id: String
    @EnvironmentObject private var router: V5Router
    var body: some View {
        if let route = V3RouteRegistry.route(id) {
            if route.target.hasPrefix("ai.") || route.target.hasSuffix(".prompt") || route.target.hasSuffix(".ai") || route.target == "home.ai_copy" {
                V3PromptCenter()
            } else if route.target.hasPrefix("reading.improvement") || ["reading.actions", "reading.balance", "reading.environment", "reading.career_action", "reading.relationship_action", "reading.habit"].contains(route.target) {
                V3ImprovementPage()
            } else {
                V3Page(module: .forScreen(route.screen)) {
                    V3Brand(module: .forScreen(route.screen))
                    V3Panel {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(route.label).font(V5Typography.song(.title2, emphasis: true))
                            Text("功能开发中 · 尚未接入").font(.headline)
                            Text("此入口已建立，当前尚无可验证的真实结果。不会替你生成或保存示例数据。")
                            if route.screen == "bazi" { NavigationLink("前往已有八字专业工作台") { BaziHomeView() } }
                            if route.screen == "ziwei" { NavigationLink("前往已有紫微专业工作台") { ZiweiHomeView() } }
                            if route.screen == "qimen" { NavigationLink("前往已有奇门排盘") { QimenHomeView() } }
                            if route.screen == "fengshui" { NavigationLink("前往已有堪舆勘察") { V5SurveyPage() } }
                        }
                    }.accessibilityIdentifier("locked.destination." + id)
                }.navigationTitle(route.label)
            }
        } else {
            ContentUnavailableView("入口配置缺失", systemImage: "exclamationmark.triangle", description: Text(id))
        }
    }
}
