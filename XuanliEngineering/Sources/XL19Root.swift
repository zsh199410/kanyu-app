import SwiftUI
import UIKit

// Partial integration target: no fabricated charts and no release claim.
struct XL19Root: View {
    @SceneStorage("xl19.page") private var savedPage = XL14Page.home.rawValue
    @State private var showAI = false
    @State private var showReports = false
    private var selection: Binding<XL14Page> {
        Binding(get: { XL14Page(rawValue: savedPage) ?? .home }, set: { savedPage = $0.rawValue })
    }
    var body: some View {
        XL14Shell(selection: selection) { page in
            NavigationStack {
                ZStack {
                    XL14Background(page: page)
                    XL14Particles(page: page, active: selection.wrappedValue == page && page.dark)
                    ScrollView {
                        VStack(spacing: 16) {
                            switch page {
                            case .home: home
                            case .bazi: pending(page, "八字确定性引擎尚未迁移，暂无真实排盘。")
                            case .ziwei: XL19ZiweiPending()
                            case .qimen: XL19QimenPending()
                            case .fengshui: XL19HeadingView(active: selection.wrappedValue == .fengshui)
                            }
                        }.padding(16)
                    }
                }
                .foregroundStyle(page.ink)
                .navigationTitle(page.label)
                .navigationBarTitleDisplayMode(.inline)
                .toolbarBackground(page.base, for: .navigationBar)
                .toolbarBackground(.visible, for: .navigationBar)
                .toolbarColorScheme(page.dark ? .dark : .light, for: .navigationBar)
            }
        }
        .sheet(isPresented: $showAI) { XLServiceBench() }
        .sheet(isPresented: $showReports) { XL19CoverGallery() }
    }
    private var home: some View {
        VStack(spacing: 14) {
            XL14Glass(page: .home) {
                VStack(spacing: 10) {
                    XL14Brand(logo: "XLBrand")
                    Text("玄理阁").font(.custom("NotoSerifCJKsc-SemiBold", size: 22, relativeTo: .title))
                    Text("工程验证版 · 尚未完成算法迁移").font(.caption)
                }.frame(maxWidth: .infinity)
            }
            XL14Action("AI 服务与档案", symbol: "cpu", page: .home) { showAI = true }
            XL14Action("命书封面预览", symbol: "books.vertical", page: .home) { showReports = true }
            NavigationLink("资源验收状态") { XL19AssetStatus() }
                .frame(minHeight: 44)
            XL14Notice(title: "排盘未接入", message: "本版本不会生成示例命盘来冒充真实结果。", icon: "info.circle", page: .home)
        }
    }
    private func pending(_ page: XL14Page, _ message: String) -> some View {
        XL14Notice(title: "等待真实数据", message: message, icon: "chart.bar", page: page)
    }
}

// Components compile and expose honest empty states; nonempty data must come from frozen engine adapters.
private struct XL19ZiweiPending: View {
    @State private var selected: String?
    var body: some View { XL14ZiweiWheel(slots: [], centerArt: nil, selected: $selected) }
}
private struct XL19QimenPending: View {
    @State private var selected: String?
    var body: some View { XL14QimenGrid(slots: [], selected: $selected) }
}

struct XL19CoverGallery: View {
    @Environment(\.dismiss) private var dismiss
    @State private var cover = "combined"
    private let names = ["combined":"综合","bazi":"八字","ziwei":"紫微","qimen":"奇门","fengshui":"堪舆"]
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Picker("封面类型", selection: $cover) {
                        ForEach(["combined","bazi","ziwei","qimen","fengshui"], id: \.self) { key in Text(names[key] ?? key).tag(key) }
                    }
                    XL14ReportArt(imageName: "XLReport_"+cover, title: (names[cover] ?? "")+"命书", metadata: ["封面预览 · 无排盘数据"])
                    Text("此处仅为封面预览；完整正文、长文分页、PDF 与海报仍未迁移。").font(.footnote)
                }.padding()
            }.navigationTitle("命书封面").toolbar { ToolbarItem(placement: .confirmationAction) { Button("关闭") { dismiss() } } }
        }
    }
}
