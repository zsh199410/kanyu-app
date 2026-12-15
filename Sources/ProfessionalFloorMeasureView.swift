import SwiftUI
import UIKit
import Vision

/// The imported picture is normalized for screen display and detection.
/// Rectangles are visual candidates, not verified walls, room segmentation or a building survey.
@MainActor
struct ProfessionalFloorMeasureView: View {
    let image: UIImage
    typealias P = ProfessionalFloorMeasureMath.Point
    @State private var normalized: UIImage?
    @State private var reference: [P] = []
    @State private var target: [P] = []
    @State private var known = ""
    @State private var mode = 0
    @State private var rectangles: [[P]] = []
    @State private var status = ""

    private var result: Double? {
        guard let normalized, let length = Double(known) else { return nil }
        return ProfessionalFloorMeasureMath.meters(reference: reference, target: target,
            width: Double(normalized.size.width), height: Double(normalized.size.height), known: length)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("户型比例测量").font(KanyuV6.Typography.pageTitle).accessibilityAddTraits(.isHeader)
                Text("仅适用于比例一致、正投影的平面图。用图纸标注或实测已知长度校准；透视照片、拉伸图纸不能据此精确测量。")
                    .font(.footnote).foregroundStyle(Ky.sub)
                if let normalized {
                    Picker("选点方式", selection: $mode) {
                        Text("基准两点").tag(0)
                        Text("待测两点").tag(1)
                    }.pickerStyle(.segmented)
                        .accessibilityLabel("选点方式").accessibilityValue(mode == 0 ? "基准两点" : "待测两点")
                    diagram(normalized)
                    Text("基准：\(reference.count)/2 · 待测：\(target.count)/2")
                        .font(.caption)
                        .accessibilityLabel("选点进度，基准已选 \(reference.count) 个共 2 个，待测已选 \(target.count) 个共 2 个")
                    HStack {
                        Button("重选基准") { reference = []; target = []; mode = 0 }.buttonStyle(.bordered)
                        Button("重选待测") { target = []; mode = 1 }.buttonStyle(.bordered)
                    }
                    TextField("基准实际长度（米）", text: $known)
                        .accessibilityLabel("基准实际长度，米")
                        .keyboardType(.decimalPad).textFieldStyle(.roundedBorder)
                    if let result {
                        Text("图纸比例估算：约 " + String(format: "%.2f", result) + " 米").font(.headline)
                            .accessibilityLabel("图纸比例估算约 \(String(format: "%.2f", result)) 米，仅为图纸比例换算")
                        Text("仅为图纸比例换算，不是实地测距或建筑测绘结果。").font(.caption).foregroundStyle(Ky.sub)
                    } else {
                        Text("请选择两组有效端点并输入已知长度。").font(.caption).foregroundStyle(Ky.sub)
                    }
                    Button("检测矩形边界候选") { detect(normalized) }.buttonStyle(.bordered)
                    if !rectangles.isEmpty {
                        Text("检测到 \(rectangles.count) 个视觉矩形候选（按面积从大到小）；橙色边框可能是房间、家具、图框或其他图形，不自动认定为房间。")
                            .font(.caption)
                        ForEach(Array(rectangles.enumerated()), id: \.offset) { index, polygon in
                            Text(candidateText(index: index, polygon: polygon, bitmap: normalized))
                                .font(.caption).foregroundStyle(Ky.sub)
                        }
                        Text("大白话：面积占比是候选框占整张图纸的比例，长宽比看框是方是长，长边方向角只是图纸上的倾斜角度、不是房屋坐向；坐向以罗盘锁定为准，候选框须人工核对是不是房间。")
                            .font(.caption).foregroundStyle(Ky.sub)
                        Button("清除候选边框") { rectangles = []; status = "" }.buttonStyle(.bordered)
                    }
                }
                if !status.isEmpty { Text(status).font(.footnote).foregroundStyle(Ky.sub) }
                Text("仅本页临时分析，不修改原图、案件存档、坐向或九宫；不上传图纸。")
                    .font(.caption).foregroundStyle(Ky.sub)
            }.padding(16)
        }.background(Ky.bg).navigationTitle("图纸测量辅助")
            .onAppear { if normalized == nil { prepare() } }
    }

    private func prepare() {
        let size = image.size
        guard size.width.isFinite, size.height.isFinite, size.width > 0, size.height > 0 else {
            status = "无法读取图纸尺寸。"; return
        }
        let scale = min(1, 1600 / max(size.width, size.height))
        let fitted = CGSize(width: max(1, floor(size.width * scale)), height: max(1, floor(size.height * scale)))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1; format.opaque = true
        normalized = UIGraphicsImageRenderer(size: fitted, format: format).image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(origin: .zero, size: fitted))
            image.draw(in: CGRect(origin: .zero, size: fitted))
        }
    }

    private func diagram(_ bitmap: UIImage) -> some View {
        let ratio = bitmap.size.width / bitmap.size.height
        return Image(uiImage: bitmap).resizable().aspectRatio(ratio, contentMode: .fit)
            .overlay {
                GeometryReader { g in
                    let size = g.size
                    ZStack {
                        Canvas { ctx, canvas in
                            func screen(_ p: P) -> CGPoint {
                                CGPoint(x: CGFloat(p.x) * canvas.width, y: CGFloat(p.y) * canvas.height)
                            }
                            for polygon in rectangles {
                                guard let first = polygon.first else { continue }
                                var path = Path(); path.move(to: screen(first))
                                for point in polygon.dropFirst() { path.addLine(to: screen(point)) }
                                path.closeSubpath()
                                ctx.stroke(path, with: .color(.orange), lineWidth: 2)
                            }
                            for (points, color) in [(reference, Color.blue), (target, Color.red)] {
                                if points.count == 2 {
                                    var line = Path(); line.move(to: screen(points[0])); line.addLine(to: screen(points[1]))
                                    ctx.stroke(line, with: .color(color), lineWidth: 2)
                                }
                                for p in points {
                                    let pt = screen(p)
                                    let dot = Path(ellipseIn: CGRect(x: pt.x - 4, y: pt.y - 4, width: 8, height: 8))
                                    ctx.fill(dot, with: .color(color))
                                }
                            }
                        }
                        Color.clear.contentShape(Rectangle())
                            .gesture(SpatialTapGesture().onEnded { tap in
                                guard size.width > 0, size.height > 0 else { return }
                                let p = P(x: Double(tap.location.x / size.width), y: Double(tap.location.y / size.height))
                                guard p.valid else { return }
                                if mode == 0 {
                                    if reference.count == 2 { reference = []; target = [] }
                                    reference.append(p)
                                } else {
                                    if target.count == 2 { target = [] }
                                    target.append(p)
                                }
                            })
                    }
                }
            }
            .accessibilityLabel("图纸测量选点区域")
            .accessibilityHint("在图纸上点选\(mode == 0 ? "基准" : "待测")两点")
            .accessibilityValue("基准已选 \(reference.count) 个，待测已选 \(target.count) 个")
    }

    private func detect(_ bitmap: UIImage) {
        rectangles = []; status = ""
        guard let cg = bitmap.cgImage else { status = "图纸无法识别。"; return }
        let request = VNDetectRectanglesRequest()
        request.maximumObservations = 24
        request.minimumConfidence = 0.6
        request.minimumSize = 0.05
        request.minimumAspectRatio = 0.15
        do {
            try VNImageRequestHandler(cgImage: cg, orientation: .up).perform([request])
            rectangles = (request.results ?? []).map { observation in
                [observation.topLeft, observation.topRight, observation.bottomRight, observation.bottomLeft].map {
                    P(x: Double($0.x), y: 1 - Double($0.y))
                }
            }.filter { $0.allSatisfy(\.valid) }
            rectangles.sort { polygonArea($0) > polygonArea($1) }
            status = rectangles.isEmpty ? "没有可靠矩形候选，可继续人工选点。" : "候选仅供人工核对，不自动认定为房间。"
        } catch { status = "本机边界候选检测失败，可继续人工选点。" }
    }
    private func polygonArea(_ polygon: [P]) -> Double {
        guard polygon.count >= 3 else { return 0 }
        var sum = 0.0
        for i in polygon.indices {
            let a = polygon[i], b = polygon[(i + 1) % polygon.count]
            sum += a.x * b.y - b.x * a.y
        }
        return abs(sum) / 2
    }
    private func candidateText(index: Int, polygon: [P], bitmap: UIImage) -> String {
        let w = Double(bitmap.size.width), h = Double(bitmap.size.height)
        var sides: [(length: Double, angle: Double)] = []
        for i in polygon.indices {
            let a = polygon[i], b = polygon[(i + 1) % polygon.count]
            let dx = (b.x - a.x) * w, dy = (b.y - a.y) * h
            sides.append((hypot(dx, dy), atan2(dy, dx) * 180 / .pi))
        }
        let lengths = sides.map(\.length).sorted()
        let ratio = (lengths.first ?? 0) > 0 ? (lengths.last ?? 0) / (lengths.first ?? 1) : 0
        var angle = sides.max { $0.length < $1.length }?.angle ?? 0
        if angle < 0 { angle += 180 }
        return "候选\(index + 1)：面积占比约 \(String(format: "%.1f", polygonArea(polygon) * 100))% · 长宽比约 \(String(format: "%.2f", ratio)) · 长边方向角约 \(String(format: "%.0f", angle))°（图纸坐标）"
    }
}
