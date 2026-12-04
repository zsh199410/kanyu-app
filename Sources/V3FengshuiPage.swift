import SwiftUI
import PhotosUI
import ImageIO

struct V3Floorplan: Codable {
    let ownerID: UUID
    var centerX: Double = 0.5
    var centerY: Double = 0.5
    var orientation: Double? = nil
    var checked: Set<String> = []
}
actor V3FloorplanFiles {
    static let shared = V3FloorplanFiles()
    private func directory(_ id: UUID) throws -> URL {
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("V3Floorplans", isDirectory: true).appendingPathComponent(id.uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }
    func load(_ id: UUID) throws -> (V3Floorplan, UIImage?) {
        let dir = try directory(id)
        let json = dir.appendingPathComponent("plan.json")
        guard FileManager.default.fileExists(atPath: json.path) else { return (V3Floorplan(ownerID: id), nil) }
        let plan = try JSONDecoder().decode(V3Floorplan.self, from: Data(contentsOf: json))
        guard plan.ownerID == id else { throw CocoaError(.fileReadCorruptFile) }
        return (plan, decode(try? Data(contentsOf: dir.appendingPathComponent("plan.png"))))
    }
    func decode(_ data: Data?) -> UIImage? {
        guard let data, data.count <= 32 * 1024 * 1024, let source = CGImageSourceCreateWithData(data as CFData, nil),
              let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: 1800, kCGImageSourceShouldCacheImmediately: true] as CFDictionary) else { return nil }
        return UIImage(cgImage: cg)
    }
    func save(_ plan: V3Floorplan, image: UIImage?) throws {
        let dir = try directory(plan.ownerID)
        if let image {
            guard let png = image.pngData() else { throw CocoaError(.fileWriteUnknown) }
            try png.write(to: dir.appendingPathComponent("plan.png"), options: [.atomic, .completeFileProtection])
        }
        try JSONEncoder().encode(plan).write(to: dir.appendingPathComponent("plan.json"), options: [.atomic, .completeFileProtection])
    }
}
struct V3FengshuiPage: View {
    @EnvironmentObject private var people: PeopleStore
    @EnvironmentObject private var router: V5Router
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var plan: V3Floorplan?
    @State private var image: UIImage?
    @State private var selectedImage: PhotosPickerItem?
    @State private var layer = 0
    @State private var observationIndex = 0
    @State private var error: String?
    @State private var saving = false
    @State private var saved = false
    private let improvements = ["保持采光与空气流通", "清理主要通道，避免绊倒风险", "保持工作与休息区域整洁", "按实际居住需要检查收纳与动线"]
    var body: some View {
        V3Page(module: .fengshui, scrollID: "locked.fengshui.page") {
            V3Brand(module: .fengshui)
            V3CurrentPersonCard()
            ScrollView(.horizontal) { HStack { ForEach(["residence", "office", "shop", "site"], id: \.self) { key in V3RouteButton(id: "fengshui." + key) { Text(V3RouteRegistry.route("fengshui." + key)?.label ?? key).font(.caption).padding(.horizontal, 10) } } } }
            V3Panel {
                if typeSize.isAccessibilitySize {
                    orientationDetails
                } else {
                    V3VisualPair(leadingRatio: 0.49) {
                        V3CompassOrnament(heading: plan?.orientation)
                            .frame(maxWidth: .infinity)
                    } trailing: {
                        orientationDetails
                    }
                }
            }
            V3Heading(title: "户型九宫与八方分析")
            if let image {
                V3Panel {
                    VStack(spacing: 8) {
                        Picker("叠加图层", selection: $layer) { Text("九宫分区").tag(0); Text("八方方位").tag(1); Text("二十四山").tag(2) }.pickerStyle(.segmented)
                        if !typeSize.isAccessibilitySize {
                            HStack(spacing: 5) {
                                V3Art(name: ["R08_nine_palace_overlay", "R09_eight_direction_ring", "R10_twentyfour_mountain_ring"][min(max(layer, 0), 2)])
                                    .frame(width: 32, height: 32)
                                Text("图层示意 · 实际方位按已确认朝向绘制").font(.caption2)
                                Spacer(minLength: 0)
                            }
                        }
                        GeometryReader { geo in
                            ZStack {
                                if let fitted = V3PrecisionGeometry.fit(image: image.size, in: CGRect(origin: .zero, size: geo.size)) {
                                    Image(uiImage: image).resizable().scaledToFit()
                                        .frame(width: fitted.width, height: fitted.height)
                                        .position(x: fitted.midX, y: fitted.midY)
                                    V3PlanOverlay(center: CGPoint(x: plan?.centerX ?? 0.5, y: plan?.centerY ?? 0.5), orientation: plan?.orientation, layer: layer)
                                        .frame(width: fitted.width, height: fitted.height)
                                        .position(x: fitted.midX, y: fitted.midY)
                                }
                            }.contentShape(Rectangle()).onTapGesture { location in
                                guard let fitted = V3PrecisionGeometry.fit(image: image.size, in: CGRect(origin: .zero, size: geo.size)),
                                      let point = V3PrecisionGeometry.normalized(location, in: fitted) else { return }
                                plan?.centerX = Double(point.x)
                                plan?.centerY = Double(point.y)
                                saved = false
                            }
                        }.aspectRatio(image.size.width / max(image.size.height, 1), contentMode: .fit)
                            .accessibilityLabel("本人导入的户型图").accessibilityHint("点击图面设置中心；也可使用下方中心坐标调节")
                        if layer != 0 && plan?.orientation == nil {
                            Text("尚未确认朝向，暂不绘制方位扇区。").font(.caption)
                        }
                        if let plan {
                            Slider(value: Binding(get: { plan.centerX }, set: { self.plan?.centerX = $0; saved = false }), in: 0...1) { Text("中心横向位置") }
                            Slider(value: Binding(get: { plan.centerY }, set: { self.plan?.centerY = $0; saved = false }), in: 0...1) { Text("中心纵向位置") }
                            Slider(value: Binding(get: { plan.orientation ?? 0 }, set: { self.plan?.orientation = $0; saved = false }), in: 0...359, step: 1) { Text("朝向角度") }
                        }
                    }
                }
            } else { V3Panel { VStack(spacing: 8) { if !typeSize.isAccessibilitySize { V3Art(name: "lv_gemini_fengshui_floorplan_empty").frame(height: 120).accessibilityHidden(true) }; Text("尚未导入户型图。不会使用效果图中的示例户型代替你的房屋。").font(.subheadline) } } }
            PhotosPicker(selection: $selectedImage, matching: .images) { Text("导入本人授权户型图").frame(maxWidth: .infinity, minHeight: 48) }.disabled(people.currentPerson == nil).accessibilityIdentifier("locked.fengshui.plan_import")
            V3VisualPair {
                V3Panel {
                    VStack(alignment: .leading, spacing: 6) {
                        V3Heading(title: "户型概览")
                        Text(image == nil ? "尚未导入户型" : "已导入本人户型图").font(.caption)
                        if let orientation = plan?.orientation {
                            Text("标注朝向 " + String(Int(orientation)) + "°").font(.caption)
                        } else { Text("朝向待确认").font(.caption) }
                        if let plan {
                            Text("已勾选改善事项 " + String(plan.checked.count)).font(.caption)
                        }
                    }
                }
            } trailing: {
                V3Panel {
                    VStack(alignment: .leading, spacing: 6) {
                        V3Heading(title: "资料状态")
                        V3DataLine(title: "户型", value: image == nil ? nil : "本人导入")
                        V3DataLine(title: "朝向", value: plan?.orientation.map { String(format: "%.0f°", $0) })
                        Text("未测项目不评分").font(.caption2)
                    }
                }
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: typeSize.isAccessibilitySize ? 1 : 2), spacing: 4) {
                ForEach(Array(["环境布局", "采光通风", "动线建议", "传统依据"].enumerated()), id: \.offset) { index, title in
                    Button { observationIndex = index } label: {
                        V3JadePill(title: title, symbol: ["house", "sun.max", "arrow.triangle.branch", "book"][index], selected: observationIndex == index, module: .fengshui)
                    }.buttonStyle(.plain)
                        .accessibilityIdentifier("locked.fengshui.observation.\(index)")
                        .accessibilityAddTraits(observationIndex == index ? .isSelected : [])
                }
            }
            V3Heading(title: "环境布局分析", detail: "观察指引")
            V3Panel {
                V3ObservationCarousel(entries: [
                    V3IllustratedObservation(id: "layout", title: "整体格局", description: "示意图：检查空间功能、家具布置和主要通道；未现场评估。", art: "lv_pro_FengshuiCourtyardInterior"),
                    V3IllustratedObservation(id: "light", title: "采光通风", description: "检查主要房间自然采光、窗户通风及潮湿问题；实际情况需现场确认。", art: "lv_gemini_fengshui_home_env"),
                    V3IllustratedObservation(id: "movement", title: "动线建议", description: "检查主要通道是否畅通，避免堆放物品遮挡出入口；不从示意图推断实际房屋。", art: "lv_gemini_fengshui_office_env"),
                    V3IllustratedObservation(id: "basis", title: "传统依据", description: "方位与形势是传统文化解释框架；实际安全、通风、采光应独立评估。", art: "lv_gemini_fengshui_residence")
                ], module: .fengshui, selection: $observationIndex)
            }
            V3Panel {
                V3Heading(title: "传统风水依据")
                Text("传统典籍与实地观察分开呈现，不使用未经核实的古籍原句。").font(.caption)
                V3RouteButton(id: "tools.classics") {
                    Label("查看古籍参考", systemImage: "book").frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            V3Heading(title: "改善建议清单")
            V3Panel {
                VStack(alignment: .leading, spacing: 6) {
                    if !typeSize.isAccessibilitySize {
                        V3Art(name: "lv_gemini_shared_bamboo").frame(height: 48).accessibilityHidden(true)
                    }
                    Text("以下为现实生活建议，不承诺改运、消灾或治疗效果。").font(.caption)
                    ForEach(improvements, id: \.self) { item in
                        Toggle(item, isOn: Binding(get: { plan?.checked.contains(item) == true }, set: { value in if value { plan?.checked.insert(item) } else { plan?.checked.remove(item) }; saved = false })).font(.subheadline)
                    }
                }
                .background {
                    if !typeSize.isAccessibilitySize {
                        V3Art(name: "lv_gemini_fengshui_celadon_card").opacity(0.3).accessibilityHidden(true)
                    }
                }
            }
            Button {
                guard let current = people.currentPerson, let plan, plan.ownerID == current.id else { return }
                saving = true; error = nil
                Task {
                    do { try await V3FloorplanFiles.shared.save(plan, image: image); if people.currentPerson == current { saved = true } }
                    catch { self.error = "保存失败：\(error.localizedDescription)" }
                    saving = false
                }
            } label: { Text(saving ? "正在保存" : saved ? "已保存到当前人物" : "保存方案").frame(maxWidth: .infinity, minHeight: 48) }.disabled(plan == nil || saving).accessibilityIdentifier("locked.fengshui.save")
            if let error { Text(error).font(.caption).foregroundStyle(.red) }
            V3RouteButton(id: "fengshui.prompt") { V3Panel { Text("生成 AI 提示词") } }
            V3ModuleEntries(screen: "fengshui")
            if !typeSize.isAccessibilitySize {
                // Decorative reference only; the actual compass above remains native.
                V3Art(name: "lv_pro_FengshuiLuopan").frame(height: 68).accessibilityHidden(true)
                V3Art(name: "lv_gemini_shared_divider").frame(height: 32).accessibilityHidden(true)
                V3Art(name: "lv_gemini_fengshui_landscape_footer").frame(height: 64).accessibilityHidden(true)
            }
        }
            .task(id: people.currentPerson?.id) {
                plan = nil; image = nil; saved = false; error = nil; selectedImage = nil; observationIndex = 0
                guard let person = people.currentPerson else { return }
                do {
                    let loaded = try await V3FloorplanFiles.shared.load(person.id)
                    guard !Task.isCancelled, people.currentPerson?.id == person.id else { return }
                    plan = loaded.0; image = loaded.1
                } catch { self.error = "无法读取该人物的户型资料：\(error.localizedDescription)" }
            }
            .task(id: selectedImage) {
                guard let selectedImage, let owner = people.currentPerson?.id else { return }
                do {
                    guard let data = try await selectedImage.loadTransferable(type: Data.self), let decoded = await V3FloorplanFiles.shared.decode(data) else { error = "无法读取图片，支持不超过32MB的可解码图片。"; return }
                    guard !Task.isCancelled, people.currentPerson?.id == owner, plan?.ownerID == owner else { return }
                    image = decoded; saved = false
                } catch { self.error = "导入失败：\(error.localizedDescription)" }
            }
    }
    private var orientationDetails: some View {
        VStack(alignment: .leading, spacing: 5) {
            V3Heading(title: "朝向与坐向")
            if let orientation = plan?.orientation {
                Text("手动标注朝向 " + String(Int(orientation)) + "°").font(V5Typography.song(.title3))
            } else { Text("尚未标注朝向").font(.subheadline) }
            Text("以本人导入户型和实际确认朝向为准。").font(.caption)
            NavigationLink("原有罗盘与勘察记录") { V5SurveyPage() }.frame(minHeight: 44)
        }
    }
}
struct V3PlanOverlay: View {
    let center: CGPoint
    let orientation: Double?
    let layer: Int
    var body: some View {
        Canvas { context, size in
            let c = CGPoint(x: center.x * size.width, y: center.y * size.height)
            var path = Path()
            if layer == 0 {
                for n in 1...2 { let f = CGFloat(n) / 3; path.move(to: .init(x: c.x + size.width * (f - 0.5), y: 0)); path.addLine(to: .init(x: c.x + size.width * (f - 0.5), y: size.height)); path.move(to: .init(x: 0, y: c.y + size.height * (f - 0.5))); path.addLine(to: .init(x: size.width, y: c.y + size.height * (f - 0.5))) }
            } else if let orientation = V3PrecisionGeometry.bearing(orientation) {
                let count = layer == 1 ? 8 : 24
                for n in 0..<count { let a = Double(n) * .pi * 2 / Double(count) + orientation * .pi / 180; path.move(to: c); path.addLine(to: .init(x: c.x + CGFloat(cos(a)) * size.width, y: c.y + CGFloat(sin(a)) * size.height)) }
            }
            context.stroke(path, with: .color(V3Module.fengshui.gold), lineWidth: 1)
            context.fill(Path(ellipseIn: CGRect(x: c.x - 4, y: c.y - 4, width: 8, height: 8)), with: .color(.red))
        }.clipped().allowsHitTesting(false).accessibilityHidden(true)
    }
}
