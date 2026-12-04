import SwiftUI
import QuickLook
import PDFKit
import UIKit

struct V3LockedShell: View {
    @StateObject private var router = V5Router(tabCount: 5)
    @Environment(\.dynamicTypeSize) private var typeSize
    private var module: V3Module { V3Module.allCases[min(max(router.tab, 0), 4)] }
    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $router.tab) {
                root(0) { V3HomePage() }.tag(0)
                root(1) { V3BaziPage() }.tag(1)
                root(2) { V3ZiweiPage() }.tag(2)
                root(3) { V3QimenPage() }.tag(3)
                root(4) { V3FengshuiPage() }.tag(4)
            }.frame(maxWidth: .infinity, maxHeight: .infinity)
            HStack(spacing: 0) {
                ForEach(Array(V3Module.allCases.enumerated()), id: \.offset) { index, item in
                    Button { router.tab = index } label: {
                        VStack(spacing: 3) {
                            if !typeSize.isAccessibilitySize { V3NavigationGlyph(module: item).frame(width: 25, height: 25).accessibilityHidden(true) }
                            Text(item.title).font(V5Typography.song(.caption, emphasis: true))
                        }.frame(maxWidth: .infinity, minHeight: typeSize.isAccessibilitySize ? 80 : 64)
                            .foregroundStyle(router.tab == index ? module.ink : module.ink.opacity(0.65))
                            .background { if router.tab == index { V3RailSelection(module: module) } }
                            .contentShape(Rectangle())
                    }.buttonStyle(.plain).accessibilityIdentifier("locked.global.tab_" + item.rawValue)
                        .accessibilityLabel(item.title).accessibilityAddTraits(router.tab == index ? .isSelected : [])
                }
            }
            .padding(4)
            .background { V3CapsuleRailSurface(module: module) }
            .padding(.horizontal, 10).padding(.vertical, 5)
            .background(module.paper.ignoresSafeArea(edges: .bottom))
        }
        .environmentObject(router).tint(module.ink)
        .preferredColorScheme(module.dark ? .dark : .light)
        #if DEBUG
        .overlay(alignment: .topTrailing) {
            if ProcessInfo.processInfo.arguments.contains("-v3ArtDiagnostics") {
                V3ArtProbeBadge()
            }
        }
        #endif
    }
    private func root<Content: View>(_ index: Int, @ViewBuilder content: @escaping () -> Content) -> some View {
        V5NativeNavigationRoot(stack: router.stack(for: index), content: content)
    }
}
/// Native line work, never an image containing a label or live chart data.
struct V3NavigationGlyph: View {
    let module: V3Module
    var body: some View {
        Canvas { context, size in
            let w = size.width, h = size.height
            var p = Path()
            switch module {
            case .home:
                p.move(to: .init(x: 0, y: h * 0.4)); p.addLines([.init(x: w * 0.5, y: 0), .init(x: w, y: h * 0.4)])
                p.addRect(.init(x: w * 0.15, y: h * 0.4, width: w * 0.7, height: h * 0.56)); p.addRect(.init(x: w * 0.42, y: h * 0.62, width: w * 0.16, height: h * 0.34))
            case .bazi:
                for n in 0..<3 { p.addRoundedRect(in: .init(x: 1, y: CGFloat(n) * h / 3 + 1, width: w - 2, height: h / 4), cornerSize: .init(width: 3, height: 3)) }
                p.move(to: .init(x: w / 2, y: 0)); p.addLine(to: .init(x: w / 2, y: h))
            case .ziwei:
                p.addEllipse(in: .init(x: 1, y: 1, width: w * 0.75, height: h * 0.9))
                p.move(to: .init(x: w * 0.72, y: 0)); p.addLine(to: .init(x: w * 0.72, y: h * 0.38))
                p.move(to: .init(x: w * 0.53, y: h * 0.19)); p.addLine(to: .init(x: w * 0.92, y: h * 0.19))
            case .qimen:
                for y in 0..<3 { for x in 0..<3 { p.addEllipse(in: .init(x: CGFloat(x) * w / 3 + 1, y: CGFloat(y) * h / 3 + 1, width: w / 4, height: h / 4)) } }
            case .fengshui:
                p.addEllipse(in: .init(x: 1, y: 1, width: w - 2, height: h - 2))
                p.move(to: .init(x: w * 0.65, y: h * 0.2)); p.addLines([.init(x: w * 0.35, y: h * 0.8), .init(x: w * 0.45, y: h * 0.45), .init(x: w * 0.65, y: h * 0.2)])
            }
            context.stroke(p, with: .foreground, style: StrokeStyle(lineWidth: 1.7, lineCap: .round, lineJoin: .round))
        }
    }
}
struct V3HomePage: View {
    @EnvironmentObject private var people: PeopleStore
    @EnvironmentObject private var router: V5Router
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var picker = false
    @State private var showingCreatePerson = false
    private var columns: [GridItem] { Array(repeating: GridItem(.flexible(), spacing: 6), count: typeSize.isAccessibilitySize ? 1 : 2) }
    private var toolColumns: [GridItem] { Array(repeating: GridItem(.flexible(), spacing: 5), count: typeSize.isAccessibilitySize ? 2 : 4) }
    var body: some View {
        V3Page(module: .home, scrollID: "home.scroll") {
            V3Brand(module: .home).accessibilityElement(children: .contain)
                .accessibilityIdentifier("locked.home")
            V3Panel {
                HStack(spacing: 8) {
                    if !typeSize.isAccessibilitySize {
                        V3Art(name: "lv_pro_MascotDaoistFan")
                            .frame(width: 70, height: 76).accessibilityHidden(true)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text(people.currentPerson?.name ?? "建立命主档案").font(V5Typography.song(.title3, emphasis: true))
                        if let person = people.currentPerson {
                            Text(DisplayTimeReceipt.beijing(person.birthDate)).font(.caption)
                            Text("档案 " + String(person.id.uuidString.prefix(8))).font(.caption2.monospaced()).foregroundStyle(.secondary)
                                .accessibilityIdentifier("locked.home.owner").accessibilityValue(person.id.uuidString)
                        } else {
                            Text("添加第一位家人或命主档案").font(.caption)
                            Text("使用真实生辰，保留每位家人的独立资料").font(.caption)
                        }
                    }
                    Spacer(minLength: 0)
                    if people.people.isEmpty {
                        Button("新建档案") { showingCreatePerson = true }
                            .font(.subheadline).frame(minHeight: 48)
                    } else {
                        Button("切换命主") { picker = true }.font(.subheadline)
                            .frame(minHeight: 48).accessibilityIdentifier("locked.home.switch")
                            .accessibilityValue(people.currentPerson?.name ?? "未建档")
                            .accessibilityHint("选择本次测算使用的人物档案")
                    }
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("workspace.workbench")
            .accessibilityValue(people.currentPerson?.name ?? "未建档")
            V3RouteButton(id: "home.fortune") {
                V3Panel {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 8) {
                            fortuneBadge
                            VStack(alignment: .leading, spacing: 3) {
                                Text("今日宜忌与趋势").font(V5Typography.song(.subheadline, emphasis: true))
                                Text("查看当日历法与传统参考").font(.caption2)
                            }
                            Spacer(minLength: 0)
                            if !typeSize.isAccessibilitySize {
                                V3Art(name: "lv_pro_HomeLotus").frame(width: 48, height: 42).accessibilityHidden(true)
                            }
                            Text("详情 ›").font(.caption)
                        }
                        VStack(alignment: .leading, spacing: 6) {
                            fortuneBadge
                            Text("查看当日历法与传统参考 ›").font(.caption)
                        }
                    }
                }
            }
            V3Heading(title: "核心排盘", detail: "四柱 · 斗数 · 奇门 · 风水")
            LazyVGrid(columns: columns, spacing: 8) {
                feature("home.bazi", title: "八字排盘", subtitle: "四柱五行分布\n命局格局分析", module: .bazi)
                feature("home.ziwei", title: "紫微斗数", subtitle: "十二宫星盘\n四化大限流年", module: .ziwei)
                feature("home.qimen", title: "奇门遁甲", subtitle: "时家九宫盘\n用事决策参考", module: .qimen)
                feature("home.fengshui", title: "堪舆风水", subtitle: "环境布局分析\n居家办公优化", module: .fengshui)
            }
            V3Heading(title: "主题解读", detail: "趋势分析 · 化解建议")
            LazyVGrid(columns: columns, spacing: 8) {
                topic("general", "综合", "命局格局 · 人生趋势")
                topic("career", "事业", "职业方向 · 发展机遇")
                topic("wealth", "财富", "财运走势 · 理财参考")
                topic("relation", "关系", "情感婚姻 · 人际相处")
                topic("wellness", "身心", "情绪管理 · 生活调养")
                topic("improvement", "化解与改善", "五行调和 · 环境布局")
            }
            V3Panel {
                VStack(alignment: .leading, spacing: 7) {
                    Text("✧ AI 智能解读").font(V5Typography.song(.title3, emphasis: true))
                    Text("基于当前命主真实排盘 · 本地生成专业提示词").font(.caption)
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .center, spacing: 6) {
                            if !typeSize.isAccessibilitySize {
                                V3Art(name: "lv_pro_MascotDaoistWriting")
                                    .frame(width: 88, height: 100).accessibilityHidden(true)
                            }
                            aiControls
                        }
                        aiControls
                    }
                }
            }
            V3Heading(title: "常用工具", detail: "命书 · 档案 · 设置")
            LazyVGrid(columns: toolColumns, spacing: 5) {
                ForEach(["star", "marriage", "finance", "reverse", "calendar", "classics", "more"], id: \.self) { key in
                    V3RouteButton(id: "home." + key) {
                        VStack(spacing: 4) {
                            Image(systemName: homeToolSymbol(key))
                                .font(.system(size: 17, weight: .medium))
                                .frame(width: 30, height: 30)
                                .background(V3Module.home.gold.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
                                .accessibilityHidden(true)
                            Text(V3RouteRegistry.route("home." + key)?.label ?? key)
                                .font(.caption2).multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .padding(4)
                        .background { V3GildedSurface(module: .home, radius: 8) }
                        .contentShape(Rectangle())
                    }
                }
            }
            HStack {
                NavigationLink("人物档案") { V5ProfilesPage() }
                    .frame(minHeight: 48).accessibilityIdentifier("locked.home.profiles")
                Spacer(); NavigationLink("个人命书") { V3OwnedReportsPage() }
                    .frame(minHeight: 48).accessibilityIdentifier("locked.home.reports")
                Spacer(); NavigationLink("全部入口") { V3RouteDirectory() }.frame(minHeight: 48)
            }.font(.caption)
            V3Panel {
                VStack(alignment: .leading, spacing: 8) {
                    Button { router.open(.palm) } label: {
                        Label("手相面相", systemImage: "hand.raised")
                            .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                            .contentShape(Rectangle())
                    }.buttonStyle(.plain)
                    Divider()
                    Button { router.open(.tool("learning")) } label: {
                        Label("白话使用指南", systemImage: "book.closed")
                            .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                            .contentShape(Rectangle())
                    }.buttonStyle(.plain).accessibilityIdentifier("home.learning")
                }
            }
            V3Heading(title: "最近使用")
            V5HomeUtilityShelf()
            Text("传统民俗参考，不构成疾病诊断、投资建议或保证性预测。").font(.caption2).foregroundStyle(.secondary)
            if !typeSize.isAccessibilitySize {
                V3Art(name: "lv_pro_HomeFooterWaves")
                    .frame(maxWidth: .infinity).frame(height: 46).accessibilityHidden(true)
            }
        }
        .navigationTitle("")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button { showingCreatePerson = true } label: {
                    Image(systemName: "person.badge.plus").frame(minWidth: 48, minHeight: 48)
                }
                .accessibilityLabel("快速新建档案")
                .accessibilityHint("新建人物档案")
                .accessibilityIdentifier("locked.home.create")
            }
        }
        .sheet(isPresented: $picker) { V5PersonPicker() }
        .sheet(isPresented: $showingCreatePerson) {
            PersonFormView(store: people, person: Person(name: "", birthEpoch: Date().timeIntervalSince1970))
        }
    }
    private func homeToolSymbol(_ key: String) -> String {
        switch key {
        case "star": return "sparkles"
        case "marriage": return "heart"
        case "finance": return "yensign.circle"
        case "reverse": return "magnifyingglass"
        case "calendar": return "calendar"
        case "classics": return "book"
        default: return "square.grid.2x2"
        }
    }
    private var fortuneBadge: some View {
        Text("✦ 今日运势").font(V5Typography.song(.subheadline, emphasis: true))
            .foregroundStyle(Color.white)
            .padding(.horizontal, 10).padding(.vertical, 9)
            .background(Color(rgb: 0x24574F), in: Capsule())
            .overlay { Capsule().strokeBorder(Color(rgb: 0xC8A464), lineWidth: 1) }
    }
    private func feature(_ id: String, title: String, subtitle: String, module: V3Module) -> some View {
        V3RouteButton(id: id) {
            V3Panel {
                if typeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(title).font(V5Typography.song(.headline, emphasis: true))
                        Text(subtitle).font(.caption).fixedSize(horizontal: false, vertical: true)
                    }.frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                } else {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 4) {
                            V3NavigationGlyph(module: module).frame(width: 17, height: 17).accessibilityHidden(true)
                            V3Seal(title: module.title)
                                .accessibilityHidden(true)
                        }
                        Text(title).font(V5Typography.song(.headline, emphasis: true))
                            .fixedSize(horizontal: false, vertical: true)
                        Text(subtitle).font(.caption2).fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.trailing, 64)
                    .frame(maxWidth: .infinity, minHeight: 84, alignment: .leading)
                    .background(alignment: .trailing) {
                        GeometryReader { geo in
                            V3Art(name: featureArt(module))
                                .frame(width: min(98, geo.size.width * 0.53), height: geo.size.height)
                                .clipped()
                                .mask { LinearGradient(colors: [.clear, .black, .black], startPoint: .leading, endPoint: .trailing) }
                                .frame(maxWidth: .infinity, alignment: .trailing)
                        }
                        .allowsHitTesting(false).accessibilityHidden(true)
                    }
                    .overlay(alignment: .bottomTrailing) {
                        Image(systemName: "chevron.right").font(.caption2.weight(.semibold))
                            .padding(5).background(.regularMaterial, in: Circle()).accessibilityHidden(true)
                    }

                }
            }
        }
    }
    private func featureArt(_ module: V3Module) -> String {
        switch module {
        case .ziwei: return "lv_pro_HomeCoreZiwei"
        case .qimen: return "lv_pro_HomeCoreQimen"
        default: return "lv_gemini_home_card_" + module.rawValue
        }
    }
    private func topic(_ key: String, _ title: String, _ detail: String) -> some View {
        V3RouteButton(id: "home." + key) {
            V3Panel {
                HStack(spacing: 4) {
                    if !typeSize.isAccessibilitySize {
                        Image(systemName: topicSymbol(key))
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(topicColor(key))
                            .frame(width: 23, height: 26)
                            .background(topicColor(key).opacity(0.10), in: RoundedRectangle(cornerRadius: 6))
                            .accessibilityHidden(true)
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text(title).font(V5Typography.song(.subheadline, emphasis: true))
                        Text(detail).font(.caption2).fixedSize(horizontal: false, vertical: true)
                    }.layoutPriority(1)
                    Spacer(minLength: 0)
                    if !typeSize.isAccessibilitySize {
                        V3Art(name: topicArt(key))
                            .frame(width: 43, height: 42)
                            .clipShape(RoundedRectangle(cornerRadius: 7)).accessibilityHidden(true)
                    }
                    Image(systemName: "chevron.right").font(.caption2).accessibilityHidden(true)
                }.frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
            }
        }
    }
    private func topicArt(_ key: String) -> String {
        switch key {
        case "general": return "lv_gemini_home_theme_general"
        case "career": return "lv_pro_ThemeShiye"
        case "wealth": return "lv_pro_ThemeCaifu"
        case "relation": return "lv_pro_ThemeGuanxi"
        case "wellness": return "lv_pro_HomeLotus"
        case "improvement": return "lv_pro_ThemeHuajie"
        default: return "lv_gemini_home_theme_general"
        }
    }
    private func topicSymbol(_ key: String) -> String {
        switch key {
        case "general": return "circle.lefthalf.filled"
        case "career": return "briefcase"
        case "wealth": return "cylinder.split.1x2"
        case "relation": return "heart"
        case "wellness": return "leaf"
        default: return "circle.righthalf.filled"
        }
    }
    private func topicColor(_ key: String) -> Color {
        switch key {
        case "relation": return V3OrnamentPalette.cinnabar
        case "wealth", "career": return V3OrnamentPalette.antiqueGold
        default: return V3OrnamentPalette.jade
        }
    }
    private var aiControls: some View {
        VStack(spacing: 5) {
            HStack(spacing: 3) {
                aiStep("home.ai_data", "读取\n排盘结果")
                Text("›").accessibilityHidden(true)
                aiStep("home.ai_topic", "选择\n解读主题")
                Text("›").accessibilityHidden(true)
                aiStep("home.ai_prompt", "生成\n专业提示词")
            }
            .padding(3)
            .background(modulePaper, in: RoundedRectangle(cornerRadius: 10))
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 5) { aiCopy; aiRun }
                VStack(spacing: 5) { aiCopy; aiRun }
            }
        }
    }
    private var modulePaper: Color { V3Module.home.paper }
    private var aiCopy: some View {
        V3RouteButton(id: "home.ai_copy") {
            Text("复制提示词").font(.caption.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(Color(rgb: 0x3D2B12))
                .background {
                    Capsule().fill(Color(rgb: 0xE9CD86))
                    V3Art(name: "O04_gold_action_blank", stretch: true).clipShape(Capsule())
                }
        }
    }
    private var aiRun: some View {
        V3RouteButton(id: "home.ai_run") {
            Text("内置 AI 解读").font(.caption.weight(.semibold))
                .foregroundStyle(Color.white)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background {
                    Capsule().fill(Color(rgb: 0x24574F))
                    V3Art(name: "O03_jade_action_blank", stretch: true).clipShape(Capsule())
                }
        }
    }
    private func aiStep(_ id: String, _ title: String) -> some View {
        V3RouteButton(id: id) {
            VStack(spacing: 4) {
                if !typeSize.isAccessibilitySize {
                    Image(systemName: id == "home.ai_data" ? "cylinder" : id == "home.ai_topic" ? "square.grid.2x2" : "doc.text")
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(V3OrnamentPalette.jade)
                        .accessibilityHidden(true)
                }
                Text(title).font(.caption).multilineTextAlignment(.center)
            }.frame(maxWidth: .infinity)
        }
    }
}


/// Read-only access to actual report files, scoped to the selected UUID.
struct V3OwnedReportsPage: View {
    @EnvironmentObject private var people: PeopleStore
    @State private var entries: [ReportHistoryEntry] = []
    @State private var preview: V3ReportPreviewRequest?
    @State private var loadedOwner: UUID?
    var body: some View {
        V3Page(module: .home) {
            if let person = people.currentPerson {
                V3Panel {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(person.name).font(.headline)
                        Text("档案 " + String(person.id.uuidString.prefix(8))).font(.caption)
                            .accessibilityIdentifier("locked.reports.owner")
                            .accessibilityValue(person.id.uuidString)
                        NavigationLink("生成命书与管理档案") {
                            PersonDetailView(person: person, store: people).id(person.id)
                        }.frame(minHeight: 48).accessibilityIdentifier("locked.reports.generate")
                        NavigationLink("四款正式海报设计") { PosterConceptGalleryView(person: person) }
                            .frame(minHeight: 48).accessibilityIdentifier("locked.reports.gallery")
                    }
                }
                if loadedOwner == person.id {
                    if entries.isEmpty { Text("当前命主暂无已生成报告") }
                    ForEach(entries) { entry in
                        V3Panel {
                            VStack(alignment: .leading, spacing: 8) {
                                V5WorkThumbnail(url: entry.url, modifiedAt: entry.generatedAt)
                                    .frame(maxWidth: 160)
                                    .accessibilityLabel("真实报告文件缩略图")
                                Text(entry.kind).font(.headline)
                                Text(V5DisplayText.dateTime(entry.generatedAt)).font(.caption2)
                                Text("\(entry.sizeKB) KB").font(.caption2)
                                DisclosureGroup("文件信息") {
                                    Text(entry.url.lastPathComponent).textSelection(.enabled)
                                    if let id = entry.personID { Text(id.uuidString).textSelection(.enabled) }
                                    if let hash = entry.hashShort { Text("内容版本：" + hash) }
                                }.font(.caption)
                                HStack {
                                    Button("预览") {
                                        if people.currentPerson?.id == entry.personID,
                                           FileManager.default.fileExists(atPath: entry.url.path) {
                                            preview = V3ReportPreviewRequest(url: entry.url, owner: person.id)
                                        } else { reload() }
                                    }.frame(minHeight: 48)
                                        .accessibilityIdentifier("locked.reports.preview." + entry.url.lastPathComponent)
                                    Spacer()
                                    ShareLink(item: entry.url) {
                                        Label("分享文件", systemImage: "square.and.arrow.up")
                                    }.frame(minHeight: 48)
                                        .accessibilityIdentifier("locked.reports.share." + entry.url.lastPathComponent)
                                }
                            }
                        }
                    }
                } else { ProgressView("读取当前命主报告") }
            } else { Text("请先选择命主") }
        }
        .navigationTitle("个人命书")
        .sheet(item: $preview) { request in
            NavigationStack {
                Group {
                    if people.currentPerson?.id == request.owner,
                       FileManager.default.fileExists(atPath: request.url.path) {
                        if request.url.pathExtension.lowercased() == "pdf" {
                            V3PDFReportPreview(url: request.url)
                        } else {
                            V3NativeReportPreview(url: request.url)
                                .accessibilityIdentifier("locked.reports.native_preview")
                        }
                    } else {
                        Text("当前命主报告已不可用")
                    }
                }
                .navigationTitle(request.url.lastPathComponent)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("完成") { preview = nil }
                    }
                }
            }
        }
        .task(id: people.currentPerson?.id) { reload() }
        .onAppear { reload() }
        .refreshable { reload() }
        .onChange(of: people.currentPerson?.id) { _, _ in preview = nil }
    }
    private func reload() {
        if let request = preview,
           request.owner != people.currentPerson?.id || !FileManager.default.fileExists(atPath: request.url.path) {
            preview = nil
        }
        entries = []
        loadedOwner = nil
        guard let id = people.currentPerson?.id else { return }
        entries = ReportHistory.scan().map(V5ReportOwnership.verified).filter {
            $0.personID == id && FileManager.default.fileExists(atPath: $0.url.path)
        }
        loadedOwner = id
    }
}


/// The URL and selected owner are captured together, never inferred from a filename.
private struct V3ReportPreviewRequest: Identifiable {
    let url: URL
    let owner: UUID
    var id: String { owner.uuidString + ":" + url.path }
}

/// An explicit sheet hosts the system Quick Look controller for the real file.
private struct V3NativeReportPreview: UIViewControllerRepresentable {
    let url: URL

    func makeCoordinator() -> Coordinator { Coordinator(url: url) }

    func makeUIViewController(context: Context) -> QLPreviewController {
        let controller = QLPreviewController()
        controller.dataSource = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: QLPreviewController, context: Context) {
        if context.coordinator.url != url {
            context.coordinator.url = url
            controller.reloadData()
        }
    }

    final class Coordinator: NSObject, QLPreviewControllerDataSource {
        var url: URL
        init(url: URL) { self.url = url }
        func numberOfPreviewItems(in controller: QLPreviewController) -> Int { 1 }
        func previewController(_ controller: QLPreviewController, previewItemAt index: Int) -> QLPreviewItem {
            url as NSURL
        }
    }
}


/// PDF files are opened directly rather than relying on Quick Look presentation timing.
private struct V3PDFReportPreview: View {
    let url: URL
    @State private var document: PDFDocument?
    @State private var failed = false

    var body: some View {
        VStack(spacing: 4) {
            if let document, document.pageCount > 0 {
                Text("共 \(document.pageCount) 页")
                    .font(.caption)
                    .accessibilityIdentifier("locked.reports.pdf.page_count")
                    .accessibilityValue(String(document.pageCount))
                V3PDFDocumentView(document: document)
                    .accessibilityIdentifier("locked.reports.native_preview")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if failed {
                Text("无法读取 PDF 页面，请重新生成报告。")
                    .accessibilityIdentifier("locked.reports.pdf.error")
            } else {
                ProgressView("正在读取 PDF 文件…")
            }
        }
        .task(id: url) {
            document = nil; failed = false
            guard let loaded = PDFDocument(url: url), loaded.pageCount > 0,
                  !loaded.isLocked, loaded.page(at: 0) != nil else {
                failed = true
                return
            }
            document = loaded
        }
    }
}

private struct V3PDFDocumentView: UIViewRepresentable {
    let document: PDFDocument

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.displayMode = .singlePageContinuous
        view.displayDirection = .vertical
        view.autoScales = true
        view.document = document
        if let page = document.page(at: 0) { view.go(to: page) }
        return view
    }

    func updateUIView(_ view: PDFView, context: Context) {
        if view.document !== document {
            view.document = document
            view.autoScales = true
            if let page = document.page(at: 0) { view.go(to: page) }
        }
    }
}
