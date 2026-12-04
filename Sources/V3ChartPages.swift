import SwiftUI
import UIKit
import Charts
import Photos
import CryptoKit

/// Pure engine entry points on a serial worker. Never touch the legacy mutable
/// cache dictionaries from this worker. Store results against the full Person.
actor V3ChartWorker {
    static let shared = V3ChartWorker()
    func bazi(_ person: Person) -> BaziChart { BaziEngine.paipan(clock: person.birthDate, gender: person.gender, longitude: person.useLongitude ? person.longitude : nil) }
    func ziwei(_ person: Person) -> ZiweiChart { ZiweiEngine.chart(clock: person.birthDate, gender: person.gender, longitude: person.useLongitude ? person.longitude : nil) }
    func qimen(_ date: Date) -> QimenEngine.Chart? { QimenEngine.chart(for: date) }
}
struct V3BaziPage: View {
    @EnvironmentObject private var people: PeopleStore
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var chart: BaziChart?
    @State private var owner: Person?
    @State private var reading: V3BaziReadingSnapshot?
    @State private var section = "chart"
    @State private var showOriginal = true
    @State private var professionalReading = true
    private let sections = [("chart", "八字排盘"), ("pattern", "命局分析"), ("luck", "大运流年"), ("gods", "十神关系"), ("elements", "五行详解"), ("summary", "综合论断")]
    var body: some View {
        ScrollViewReader { proxy in
            V3Page(module: .bazi, scrollID: "locked.bazi.page") {
                V3Brand(module: .bazi)
                if typeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(sections, id: \.0) { key, label in
                            sectionButton(key, label: label, proxy: proxy)
                        }
                    }
                } else {
                    ScrollView(.horizontal) {
                        HStack(spacing: 8) {
                            ForEach(sections, id: \.0) { key, label in
                                sectionButton(key, label: label, proxy: proxy)
                            }
                        }.padding(.bottom, 4)
                    }.scrollIndicators(.visible)
                    .accessibilityHint("左右滑动可查看全部六个页签")
                }
                V3CurrentPersonCard(showsManualBazi: true)
                if let chart, let person = owner, person == people.currentPerson, let reading {
                    V3Panel {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(alignment: .firstTextBaseline) {
                                Text("命局概要").font(V5Typography.song(.headline, emphasis: true))
                                Spacer(minLength: 4)
                                Text("日主 " + chart.rizhu).font(V5Typography.song(.subheadline, emphasis: true))
                                    .padding(.horizontal, 8).padding(.vertical, 4)
                                    .background(V3Module.bazi.gold.opacity(0.13), in: Capsule())
                            }
                            Text(chart.lunarText).font(.caption)
                            V3PrecisionFacts(facts: [
                                V3PrecisionFact(id: "taiyuan", label: "胎元", value: chart.taiYuan),
                                V3PrecisionFact(id: "taixi", label: "胎息", value: chart.taiXi),
                                V3PrecisionFact(id: "minggong", label: "命宫", value: chart.mingGong),
                                V3PrecisionFact(id: "shengong", label: "身宫", value: chart.shenGong)
                            ])
                            Text("排盘归属 " + String(person.id.uuidString.prefix(8))).font(.caption2)
                                .accessibilityIdentifier("locked.bazi.result.owner").accessibilityValue(person.id.uuidString)
                            Text(chart.longitude == nil ? "北京时间排盘" : "真太阳时排盘 · 按档案经度校正").font(.caption2)
                            Toggle("显示排盘原局", isOn: $showOriginal).font(.caption).accessibilityIdentifier("locked.bazi.original")
                        }
                        .background {
                            if !typeSize.isAccessibilitySize {
                                V3Art(name: "lv_gemini_shared_paper").opacity(0.3).accessibilityHidden(true)
                            }
                        }
                    }.id("chart")
                    Picker("解读方式", selection: $professionalReading) {
                        Text("专业解读").tag(true)
                        Text("白话解读").tag(false)
                    }.pickerStyle(.segmented).accessibilityIdentifier("locked.bazi.reading.mode")
                    if showOriginal {
                        V3VisualPair(leadingRatio: 0.60) {
                            V3Panel { V3PillarTable(chart: chart) }
                        } trailing: {
                            VStack(alignment: .leading, spacing: 8) {
                                V3Panel {
                                    VStack(alignment: .leading, spacing: 6) {
                                        V3Heading(title: "五行分布")
                                        V3ElementRing(values: chart.wuxingPercents)
                                    }
                                }.id("elements")
                                V3BaziStrengthCard(reading: reading)
                            }
                        }
                    } else {
                        V3Panel {
                            VStack(alignment: .leading, spacing: 6) {
                                V3Heading(title: "五行分布")
                                V3ElementRing(values: chart.wuxingPercents)
                            }
                        }.id("elements")
                        V3BaziStrengthCard(reading: reading)
                    }
                    V3VisualPair {
                        V3Panel {
                            VStack(alignment: .leading, spacing: 6) {
                                V3Heading(title: "十神关系")
                                V5TenGodLedger(chart: chart)
                            }
                        }.id("gods")
                    } trailing: {
                    V3Panel {
                        VStack(alignment: .leading, spacing: 8) {
                            if !typeSize.isAccessibilitySize {
                                V3Art(name: "R18_bazi_blank_book_scroll").frame(maxWidth: .infinity, minHeight: 72, maxHeight: 72).accessibilityHidden(true)
                            }
                            V3Heading(title: "命局分析")
                            Text("胎元 \(chart.taiYuan) · 胎息 \(chart.taiXi)")
                            Text("命宫 \(chart.mingGong) · 身宫 \(chart.shenGong)")
                            Text("\(chart.prevJieQiText)\n\(chart.nextJieQiText)").font(.caption)
                            NavigationLink("查看原有专业格局、强弱与用神分析") { BaziHomeView().id(people.currentPerson) }
                        }.font(.subheadline)
                    }.id("pattern")
                    }
                    V3BaziCoreReadingCard(reading: reading, professional: professionalReading)
                    V3Heading(title: "大运流年").id("luck")
                    if !typeSize.isAccessibilitySize {
                        V3Art(name: "lv_gemini_bazi_dayun_shanshui").frame(height: 80).accessibilityHidden(true)
                    }
                    V3Panel {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("\(chart.qiyunDirection) · 起运 \(chart.qiyunDate)").font(.caption)
                            ScrollView(.horizontal) {
                                HStack(spacing: 8) {
                                    ForEach(Array(chart.dayunGanZhi.enumerated()), id: \.offset) { index, ganZhi in
                                        NavigationLink { BaziHomeView().id(people.currentPerson) } label: {
                                            VStack(spacing: 5) {
                                                Text("\(String(chart.dayunStartYear(index))) 年起").font(.caption2)
                                                Text(ganZhi).font(V5Typography.song(.title2, emphasis: true))
                                                Image(systemName: "chevron.right").font(.caption2).accessibilityHidden(true)
                                            }.padding(8)
                                                .frame(minWidth: 64, minHeight: 72)
                                                .background { V3GildedSurface(module: .bazi, radius: 8) }
                                        }.accessibilityIdentifier("locked.bazi.decade.\(index)")
                                            .accessibilityValue(String(chart.dayunStartYear(index)))
                                    }
                                }
                            }.accessibilityIdentifier("locked.bazi.dayun.scroll")
                        }
                    }
                    V3BaziActionsCard(reading: reading).id(person.id)
                    V3Heading(title: "综合论断").id("summary")
                    if let person = owner, person == people.currentPerson {
                        NavigationLink {
                            V3BaziPosterExportPage(chart: chart, name: person.name, personID: person.id)
                                .id(person.id)
                        } label: {
                            V3Panel {
                                HStack {
                                    Image(systemName: "photo.artframe")
                                    Text("导出当前命主八字海报")
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                }.frame(minHeight: 48)
                            }
                        }
                        .accessibilityIdentifier("locked.bazi.poster")
                        .accessibilityValue(person.id.uuidString)
                    }
                    V3RouteButton(id: "bazi.full") { V3Panel { Text("阅读当前命主的完整白话解读 ›") } }
                    V3RouteButton(id: "bazi.prompt") { V3Panel { Text("生成 AI 专业提示词 ›") } }
                } else if people.currentPerson != nil { ProgressView("正在读取当前命主排盘").frame(minHeight: 100) }
                V3ModuleEntries(screen: "bazi", baziReading: owner == people.currentPerson ? reading : nil)
                if !typeSize.isAccessibilitySize {
                    V3Art(name: "lv_gemini_bazi_scroll_bottom_decor").frame(height: 64).accessibilityHidden(true)
                }
                Text("传统文化参考。比例为既有引擎的天干藏干权重，不代表人生评分。").font(.caption2)
            }
        }
        .task(id: people.currentPerson) {
            chart = nil; owner = nil; reading = nil
            guard let person = people.currentPerson else { return }
            let value = await V3ChartWorker.shared.bazi(person)
            guard !Task.isCancelled, people.currentPerson == person else { return }
            let snapshot = V3BaziReadingSnapshot(chart: value, personID: person.id)
            guard !Task.isCancelled, people.currentPerson == person else { return }
            reading = snapshot; owner = person; chart = value
        }
    }
    private func sectionButton(_ key: String, label: String, proxy: ScrollViewProxy) -> some View {
        Button {
            section = key
            proxy.scrollTo(key, anchor: .top)
        } label: {
            Text(label)
                .font(.caption)
                .fixedSize(horizontal: !typeSize.isAccessibilitySize, vertical: true)
                .padding(.horizontal, 12)
                .frame(minHeight: 48)
                .frame(maxWidth: typeSize.isAccessibilitySize ? .infinity : nil, alignment: .leading)
                .background(section == key ? V3Module.bazi.ink.opacity(0.12) : .clear, in: Capsule())
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("locked.bazi." + key)
        .accessibilityAddTraits(section == key ? .isSelected : [])
    }
}
struct V3CurrentPersonCard: View {
    var showsManualBazi = false
    @EnvironmentObject private var people: PeopleStore
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var showingPicker = false
    var body: some View {
        V3Panel {
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .center, spacing: 7) {
                    if !typeSize.isAccessibilitySize {
                        if showsManualBazi {
                            V3Art(name: "R17_bazi_round_landscape").frame(width: 52, height: 52)
                        } else {
                            Image(systemName: "person.crop.circle")
                                .font(.system(size: 34, weight: .light))
                                .foregroundStyle(V3Module.home.gold)
                                .accessibilityHidden(true)
                        }
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text(people.currentPerson?.name ?? "尚未建立命主档案").font(V5Typography.song(.headline, emphasis: true))
                        if let person = people.currentPerson {
                            Text(DisplayTimeReceipt.beijing(person.birthDate)).font(.caption)
                            Text("档案 " + String(person.id.uuidString.prefix(8))).font(.caption2.monospaced())
                                .accessibilityIdentifier("locked.chart.owner").accessibilityValue(person.id.uuidString)
                        }
                    }
                    Spacer(minLength: 0)
                }
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 5) { personActions }
                    VStack(alignment: .leading, spacing: 5) { personActions }
                }
            }
        }
        .sheet(isPresented: $showingPicker) { V5PersonPicker() }
    }
    @ViewBuilder private var personActions: some View {
        Button("切换命主") { showingPicker = true }
            .frame(minHeight: 44)
            .accessibilityIdentifier("locked.chart.switch")
            .accessibilityValue(people.currentPerson?.name ?? "未建档")
            .accessibilityHint("选择档案后更新当前排盘命主")
        NavigationLink("人物档案") { V5ProfilesPage() }
            .frame(minHeight: 44)
            .accessibilityIdentifier("locked.chart.profiles")
        if showsManualBazi {
            NavigationLink {
                V3ManualBaziPage()
            } label: {
                Label("临时排盘", systemImage: "calendar.badge.plus")
                    .frame(minHeight: 44)
            }
            .accessibilityLabel("手动录入生辰 · 临时排盘")
            .accessibilityIdentifier("locked.bazi.manual")
        }
    }
}
struct V3PillarTable: View {
    let chart: BaziChart
    @Environment(\.dynamicTypeSize) private var typeSize
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            V3Heading(title: "四柱八字")
            if typeSize.isAccessibilitySize {
                ScrollView(.horizontal) { table(compact: false).frame(minWidth: 320) }
            } else {
                table(compact: true)
            }
        }
    }
    private func table(compact: Bool) -> some View {
        Grid(horizontalSpacing: compact ? 2 : 8, verticalSpacing: compact ? 6 : 9) {
            GridRow {
                Text("四柱")
                ForEach(["年柱", "月柱", "日柱", "时柱"], id: \.self) { Text($0) }
            }.font(compact ? .caption2.weight(.semibold) : .caption.weight(.semibold))
            Divider()
            GridRow {
                Text("天干").font(compact ? .caption2 : .caption)
                ForEach(0..<4) { i in
                    Text(String(chart.pillars[i].prefix(1)))
                        .font(V5Typography.song(compact ? .title3 : .title, emphasis: true))
                        .foregroundStyle(elementColor(String(chart.pillars[i].prefix(1))))
                }
            }
            GridRow {
                Text("地支").font(compact ? .caption2 : .caption)
                ForEach(0..<4) { i in
                    Text(String(chart.pillars[i].suffix(1)))
                        .font(V5Typography.song(compact ? .title3 : .title, emphasis: true))
                }
            }
            GridRow {
                Text("藏干").font(compact ? .caption2 : .caption)
                ForEach(0..<4) { i in
                    Text(chart.hideGan[i].joined(separator: "\n"))
                        .font(compact ? .caption2 : .caption)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            GridRow {
                Text("十神").font(compact ? .caption2 : .caption)
                ForEach(0..<4) { i in
                    Text(chart.stemShiShen[i]).font(compact ? .caption2 : .caption)
                        .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 5)
        .background {
            if !typeSize.isAccessibilitySize {
                V3Art(name: "lv_gemini_bazi_sizhu_frame", fill: true)
                    .opacity(0.13).clipped().allowsHitTesting(false).accessibilityHidden(true)
            }
        }
    }
    private func elementColor(_ stem: String) -> Color {
        guard let character = stem.first, let element = BaziTables.wx[character]?.0 else { return .primary }
        return V3ElementRing.colors[["木", "火", "土", "金", "水"].firstIndex(of: element) ?? 0]
    }
}
struct V3ElementRing: View {
    let values: [Double]
    @Environment(\.dynamicTypeSize) private var typeSize
    static let names = ["木", "火", "土", "金", "水"]
    static let colors = [Color(rgb: 0x618442), Color(rgb: 0xC66543), Color(rgb: 0xAF7D29), Color(rgb: 0xDCB967), Color(rgb: 0x39879B)]
    static let art = ["lv_gemini_bazi_wuxing_mu", "lv_gemini_bazi_wuxing_huo", "lv_gemini_bazi_wuxing_tu", "lv_gemini_bazi_wuxing_jin", "lv_gemini_bazi_wuxing_shui"]
    var body: some View {
        if values.count == 5, values.allSatisfy({ $0.isFinite && $0 >= 0 }), values.reduce(0,+) > 0 {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 6) { ring; legend }
                VStack(alignment: .center, spacing: 5) { ring; legend }
            }
        } else { Text("五行数据暂不可用") }
    }
    private var ring: some View {
        Chart(0..<5, id: \.self) { i in
            SectorMark(angle: .value("占比", values[i]), innerRadius: .ratio(0.6), angularInset: 1).foregroundStyle(Self.colors[i])
        }.frame(width: typeSize.isAccessibilitySize ? 130 : 104, height: typeSize.isAccessibilitySize ? 130 : 104).chartBackground { _ in Text("五行\n构成").font(V5Typography.song(.subheadline)).multilineTextAlignment(.center) }
            .accessibilityLabel("五行构成图")
    }
    private var legend: some View {
        VStack(alignment: .leading, spacing: 6) { ForEach(0..<5) { i in HStack { Circle().fill(Self.colors[i]).frame(width: 8, height: 8); if !typeSize.isAccessibilitySize { V3Art(name: Self.art[i]).frame(width: 18, height: 18).accessibilityHidden(true) }; Text(Self.names[i]); Text(String(format: "%.1f%%", values[i])).monospacedDigit() }.font(.caption) } }
    }
}
struct V3ModuleEntries: View {
    let screen: String
    var baziReading: V3BaziReadingSnapshot? = nil
    var body: some View {
        DisclosureGroup("全部功能与交互入口") {
            ForEach(V3RouteRegistry.entries(screen)) { route in
                if let baziReading, let detail = baziReading.detail(for: route.id) {
                    NavigationLink {
                        V3BaziReadingDetail(detail: detail)
                    } label: {
                        HStack { Text(route.label).font(.subheadline); Spacer(); Text("›") }
                            .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier(route.accessibilityID)
                } else {
                    V3RouteButton(id: route.id) { HStack { Text(route.label).font(.subheadline); Spacer(); Text("›") }.frame(maxWidth: .infinity, alignment: .leading) }
                }
            }
        }.font(.caption).padding(.vertical, 8)
    }
}


/// V3 presentation only: uses the existing formal renderer, archive and editor.
/// Export controls are outside the long preview scroll view.
private struct V3BaziPosterExportPage: View {
    let chart: BaziChart
    let name: String
    let personID: UUID?
    @EnvironmentObject private var people: PeopleStore
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var style: PosterStyle = .songQingdai
    @State private var output: Export?
    @State private var error: String?
    @State private var receipt: String?
    @State private var saving = false
    @State private var editor = false
    @State private var request = UUID()

    private struct Export {
        let image: UIImage
        let url: URL
        let style: PosterStyle
        let digest: String
        let byteCount: Int
    }

    // A manual snapshot is deliberately unowned. It never enters a person's archive.
    private var contextValid: Bool {
        guard let personID else { return true }
        return people.currentPerson?.id == personID
    }

    private var validExport: Export? {
        guard contextValid,
              let output, output.style == style,
              FileManager.default.fileExists(atPath: output.url.path) else { return nil }
        return output
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Picker("海报款式", selection: $style) {
                    ForEach(PosterStyle.allCases, id: \.self) { option in
                        Text(option.rawValue).tag(option)
                    }
                }.pickerStyle(.menu)
                    .accessibilityIdentifier("海报款式")
                    .disabled(saving)
                if let personID {
                    Text(name + " · 档案 " + String(personID.uuidString.prefix(8)))
                        .font(.caption)
                        .accessibilityValue(personID.uuidString)
                    Button("打开海报编辑器（换字／换色）") { editor = true }
                        .buttonStyle(KyPrimaryButton())
                        .disabled(!contextValid || saving)
                } else {
                    Text(name + " · 临时海报（不归入人物档案）")
                        .font(.caption)
                        .accessibilityIdentifier("locked.manual.poster.subject")
                        .accessibilityValue(chart.pillars.joined(separator: " "))
                }
                Text("高清 PNG · 宽 1080 像素").font(.caption)
                if !contextValid {
                    Text("命主已切换，请返回当前命盘重新生成。")
                } else if let error {
                    V6ExportFailureCard(message: error, retry: render)
                } else if let result = validExport {
                    Image(uiImage: result.image)
                        .resizable().scaledToFit()
                        .accessibilityLabel(personID == nil ? "临时命盘海报预览" : "当前命主正式海报预览")
                } else {
                    ProgressView("正在渲染海报…")
                }
            }.padding(20)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if let result = validExport {
                VStack(spacing: 4) {
                    Text("已生成 · " + result.style.rawValue + " · " +
                         ByteCountFormatter.string(fromByteCount: Int64(result.byteCount), countStyle: .file))
                        .font(.caption2)
                        .accessibilityIdentifier("locked.poster.export.receipt")
                        .accessibilityValue(result.digest)
                    if let receipt {
                        Text(receipt).font(.caption).multilineTextAlignment(.center)
                    }
                    if typeSize.isAccessibilitySize {
                        VStack(spacing: 4) { saveButton(result); shareButton(result) }
                    } else {
                        HStack(spacing: 8) { saveButton(result); shareButton(result) }
                    }
                }
                .padding(12)
                .background(.regularMaterial)
            }
        }
        .navigationTitle("命盘海报")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $editor) {
            PosterEditorView(chart: chart, name: name, initialStyle: style, personID: personID)
        }
        .task(id: style) { render() }
        .onChange(of: people.currentPerson?.id) { _, _ in
            guard personID != nil else { return }
            request = UUID(); output = nil; receipt = nil; editor = false
        }
    }

    private func shareButton(_ result: Export) -> some View {
        ShareLink(item: result.url, preview: SharePreview("命盘海报")) {
            Label("分享海报", systemImage: "square.and.arrow.up")
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.borderedProminent)
        .accessibilityLabel("分享海报")
        .accessibilityValue(result.style.rawValue)
    }

    private func saveButton(_ result: Export) -> some View {
        Button {
            guard !saving, validExport?.url == result.url else { return }
            saving = true
            receipt = nil
            let token = request
            let file = result.url
            Task { @MainActor in
                let authorization = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
                guard request == token, contextValid,
                      validExport?.url == file else {
                    saving = false
                    return
                }
                guard authorization == .authorized || authorization == .limited else {
                    receipt = "保存失败：请在系统设置中允许添加照片后重试。"
                    saving = false
                    return
                }
                // Import the exact archived PNG, not a re-encoded UIImage.
                // Keep the durable archive intact; Photos owns its copied resource.
                PHPhotoLibrary.shared().performChanges({
                    PHAssetCreationRequest.forAsset().addResource(with: .photo, fileURL: file, options: nil)
                }) { success, error in
                    DispatchQueue.main.async {
                        saving = false
                        guard request == token, contextValid else { return }
                        receipt = success ? "已存入相册" : "保存失败：\(error?.localizedDescription ?? "未知原因，请检查相册权限后重试")"
                    }
                }
            }
        } label: {
            Label("保存到相册", systemImage: "photo.badge.plus")
                .frame(maxWidth: .infinity, minHeight: 44)
        }.buttonStyle(.bordered).disabled(saving)
            .accessibilityLabel("保存到相册")
    }

    @MainActor private func render() {
        let token = UUID(), selectedStyle = style
        request = token; output = nil; error = nil; receipt = nil
        guard contextValid else { return }
        Task { @MainActor in
            await Task.yield()
            guard request == token, contextValid, style == selectedStyle else { return }
            do {
                let scheme: ColorScheme = selectedStyle == .xuanye ? .dark : .light
                let rendered = try PosterRasterizer.render(
                    PosterView(chart: chart, name: name, style: selectedStyle)
                        .environment(\.colorScheme, scheme).environment(\.dynamicTypeSize, .large),
                    matte: selectedStyle.exportMatteColor)
                let filename = "poster-\(ReportBuilder.exportName(name.isEmpty ? "chart" : name))\(selectedStyle.fileSuffix)\(PosterExportNaming.pidSuffix(personID: personID)).png"
                let url: URL
                if personID == nil {
                    // Distinct temporary output; never associate a manual chart with a saved profile.
                    let directory = FileManager.default.temporaryDirectory
                        .appendingPathComponent("kanyu-manual-" + token.uuidString, isDirectory: true)
                    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
                    let target = directory.appendingPathComponent(filename)
                    do {
                        try rendered.pngData.write(to: target, options: .atomic)
                    } catch {
                        try? FileManager.default.removeItem(at: directory)
                        throw error
                    }
                    url = target
                } else {
                    url = try ReportExportArchive.save(rendered.pngData, fileName: filename)
                }
                guard request == token, contextValid, style == selectedStyle else { return }
                // Verify the exact file that ShareLink will present, not a synthetic receipt.
                let stored = try Data(contentsOf: url, options: .mappedIfSafe)
                guard !stored.isEmpty, stored == rendered.pngData else {
                    throw CocoaError(.fileReadCorruptFile)
                }
                let digest = SHA256.hash(data: stored).map { String(format: "%02x", $0) }.joined()
                output = Export(image: rendered.image, url: url, style: selectedStyle,
                                digest: digest, byteCount: stored.count)
            } catch {
                if request == token { self.error = error.localizedDescription }
            }
        }
    }
}

/// Temporary real calculation: no PeopleStore writes and no profile switch.
/// The primary action is outside the scrolling form and remains available above the keyboard.
private struct V3ManualBaziPage: View {
    @State private var name = ""
    @State private var gender = "M"
    @State private var birth = Date()
    @State private var useLongitude = false
    @State private var longitudeText = "107.8"
    @State private var chart: BaziChart?
    @State private var resultName = ""
    @FocusState private var nameFocused: Bool

    private var longitudeValid: Bool {
        guard useLongitude else { return true }
        guard let value = Double(longitudeText), value.isFinite else { return false }
        return (-180.0...180.0).contains(value)
    }

    var body: some View {
        VStack(spacing: 0) {
            if let chart {
                V3Page(module: .bazi) {
                    V3Panel {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(resultName).font(V5Typography.song(.title3, emphasis: true))
                            Text("临时排盘 · 未修改当前命主档案").font(.caption)
                            Text(chart.pillars.joined(separator: " "))
                                .font(.caption.monospaced())
                                .accessibilityIdentifier("locked.manual.result.pillars")
                            NavigationLink {
                                V3BaziPosterExportPage(chart: chart, name: resultName, personID: nil)
                            } label: {
                                Label("命盘海报导出", systemImage: "photo.artframe")
                                    .frame(minHeight: 44)
                            }
                            .buttonStyle(.borderedProminent)
                            .accessibilityIdentifier("locked.manual.poster")
                            Button("修改生辰") { self.chart = nil }.frame(minHeight: 44)
                        }
                    }
                    BaziResultView(chart: chart, name: resultName)
                }
            } else {
                V3Page(module: .bazi) {
                    V3Heading(title: "临时排盘", detail: "独立于当前命主")
                    V3Panel {
                        VStack(alignment: .leading, spacing: 10) {
                            TextField("命主姓名（可留空）", text: $name)
                                .textFieldStyle(.roundedBorder)
                                .focused($nameFocused)
                                .submitLabel(.done)
                                .onSubmit { nameFocused = false }
                            Picker("性别", selection: $gender) {
                                Text("乾造（男）").tag("M")
                                Text("坤造（女）").tag("F")
                            }.pickerStyle(.segmented)
                            BirthInputView(clock: $birth, useLongitude: $useLongitude, longitudeText: $longitudeText)
                            if !longitudeValid { Text("请输入 -180° 至 180° 的有效经度。").font(.caption).foregroundStyle(.red) }
                            Text("临时计算不会保存、切换或覆盖任何人物档案。").font(.caption)
                        }
                    }
                }
                .scrollDismissesKeyboard(.interactively)
                Button {
                    nameFocused = false
                    guard longitudeValid else { return }
                    let entered = name.trimmingCharacters(in: .whitespacesAndNewlines)
                    resultName = entered.isEmpty ? "临时命盘" : entered
                    chart = BaziEngine.paipan(clock: birth, gender: gender,
                                             longitude: useLongitude ? Double(longitudeText) : nil)
                } label: {
                    Text("立即排盘")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(Color(rgb: 0x24574F), in: Capsule())
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("立即排盘")
                .disabled(!longitudeValid)
                .opacity(longitudeValid ? 1 : 0.5)
                .padding(.horizontal, 14).padding(.vertical, 6)
                .background(V3Module.bazi.paper)
            }
        }
        .navigationTitle("临时排盘")
        .navigationBarTitleDisplayMode(.inline)
    }
}
