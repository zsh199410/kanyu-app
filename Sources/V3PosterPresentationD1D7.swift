import SwiftUI
import UIKit

/// Formal poster copy only. All classifications come from the already existing
/// posterXiJi result; the five-element color, direction and number correspondences
/// below are the existing traditional correspondences, not a new chart algorithm.
/// The raw InterpretItem and PosterLucky snapshots remain unchanged for provenance.
struct V3PosterConsistentCopy {
    let xi: [Int]
    let ji: [Int]
    let neutral: [Int]
    let decadeRows: [DecadeRow]

    struct DecadeRow {
        let ganZhi: String
        let startYear: Int
        let stemElement: String
        let branchElement: String
        let stemTone: String
        let branchTone: String

        var hasFavor: Bool { stemTone == "喜用" || branchTone == "喜用" }
        var hasAvoid: Bool { stemTone == "忌向" || branchTone == "忌向" }
        var label: String { "\(ganZhi)运（\(startYear)–\(startYear + 9)）" }
        var line: String {
            "\(label)：运干\(stemElement)（\(stemTone)）、运支本气\(branchElement)（\(branchTone)）"
        }
    }
    private static let names = ["木", "火", "土", "金", "水"]
    private static let colors = ["青、绿", "红、紫", "黄、棕", "白、金", "黑、蓝"]
    private static let dirs = ["东方", "南方", "中宫一带及西南、东北", "西方", "北方"]
    private static let digits = [[3, 8], [2, 7], [5, 10], [4, 9], [1, 6]]

    init(chart: BaziChart) {
        let result = InterpretEngine.posterXiJi(chart: chart)
        xi = result.xi; ji = result.ji; neutral = result.neutral
        decadeRows = chart.dayunGanZhi.enumerated().map { index, ganZhi in
            Self.decade(ganZhi: ganZhi, startYear: chart.dayunStartYear(index),
                        xi: result.xi, ji: result.ji)
        }
    }
    private func list(_ indices: [Int], mapping: [String]) -> String {
        indices.map { Self.names[$0] + "：" + mapping[$0] }.joined(separator: "；")
    }
    private func summary(mapping: [String]) -> String {
        if xi.isEmpty && ji.isEmpty { return "不预设固定喜忌，按实际需要选择。" }
        var parts: [String] = []
        if !xi.isEmpty { parts.append("喜用参考（" + list(xi, mapping: mapping) + "）") }
        if !ji.isEmpty { parts.append("忌向参考（" + list(ji, mapping: mapping) + "）") }
        if !neutral.isEmpty { parts.append("中性可用（" + list(neutral, mapping: mapping) + "）") }
        return parts.joined(separator: "；") + "。"
    }
    private var digitValues: [Int] { xi.flatMap { Self.digits[$0] } }
    var numbers: String {
        digitValues.isEmpty ? "不拘固定数" : digitValues.map(String.init).joined(separator: "、")
    }
    var floors: String {
        let values = digitValues
        return values.isEmpty ? "按实际需要" : Array(Set(values + values.map { $0 + 10 })).sorted().map(String.init).joined(separator: "、") + " 层"
    }
    var colorsAndNumbers: String {
        summary(mapping: Self.colors) + "数字参考：" + numbers + "。以上与本海报喜忌栏同用预测单口径（调候优先），仅为民间象征参考，不代表实际吉凶。"
    }
    var directions: String {
        summary(mapping: Self.dirs) + "以上与本海报喜忌栏同用预测单口径（调候优先），仅为传统方位参考，居住与工作仍以实际条件为准。"
    }
    /// Reuse the engine's stored decade sequence and canonical stem / hidden-stem
    /// tables. This is a presentation breakdown, not a new luck prediction.
    static func decade(ganZhi: String, startYear: Int, xi: [Int], ji: [Int]) -> DecadeRow {
        let stem = ganZhi.first.flatMap { BaziTables.wx[$0]?.0 } ?? "未知"
        let branch = ganZhi.last.flatMap { BaziTables.cangGan[$0]?.first }
            .flatMap { BaziTables.wx[$0]?.0 } ?? "未知"
        func tone(_ element: String) -> String {
            guard let i = names.firstIndex(of: element) else { return "未核实" }
            if xi.contains(i) { return "喜用" }
            if ji.contains(i) { return "忌向" }
            return "中性"
        }
        return DecadeRow(ganZhi: ganZhi, startYear: startYear, stemElement: stem,
                         branchElement: branch, stemTone: tone(stem), branchTone: tone(branch))
    }

    /// PDF D9 shares the same decade classifications as the formal D8 poster.
    var timeWindowSummary: String {
        let favored = decadeRows.filter(\.hasFavor)
        if favored.isEmpty { return "现有大运无明确喜用成分，不指定有利年份。" }
        return favored.map { $0.label + ($0.hasAvoid ? "（喜忌并见）" : "") }
            .joined(separator: "、") + "。含喜用不等于整个十年皆吉。"
    }

    /// G2 PDF reality advice never repeats the historic D9 time-window claim.
    var realityAdvice: String {
        "明确目标、预算、合作及借贷边界；职业、居住、婚嫁与投资以现实条件为准；" +
        "健康问题依据正规医学评估；颜色、数字、方位仅作民俗象征参考。"
    }

    var remedy: String {
        func namesFor(_ indices: [Int]) -> String {
            indices.map { Self.names[$0] }.joined(separator: "、")
        }
        var classification: [String] = []
        if !xi.isEmpty { classification.append("喜用" + namesFor(xi)) }
        if !ji.isEmpty { classification.append("忌向" + namesFor(ji)) }
        if !neutral.isEmpty { classification.append(namesFor(neutral) + "中性（可用）") }
        let scope = xi.isEmpty && ji.isEmpty ? "本盘不预设固定喜忌。" :
            classification.joined(separator: "；") + "。"
        let favored = decadeRows.filter(\.hasFavor)
        let windows = favored.isEmpty
            ? "现有大运无明确喜用成分，不强行指定有利年份。"
            : "含喜用成分（运干或运支本气属喜用）的运段：" +
                favored.map { $0.label + ($0.hasAvoid ? "（喜忌并见）" : "") }.joined(separator: "、") + "。"
        let table = decadeRows.isEmpty ? "暂无大运序列。" :
            decadeRows.map(\.line).joined(separator: "；") + "。"
        let direction = xi.isEmpty ? "不限定行业、城市或方位。" :
            "行业、城市、方位仅按喜用" + namesFor(xi) + "作传统象征参考。"
        return "【口径】" + scope + "与本海报喜忌栏统一（调候优先）。" +
            "【时间表】" + windows + "含喜用不等于整个十年皆吉；喜忌并见须分开看，不凭此决定升学、婚嫁、置业等大事。" +
            "【逐运核对】" + table +
            "【修身路】改过、积善、谦德，把日常行为落实到可执行的小事。" +
            "【借势路】" + direction + "居住、职业和投资以现实条件为准。" +
            "【象征路】颜色、数字与方位采用同一喜忌口径，不为所谓开运物付高价。" +
            "【现实路】明确目标、预算与合作边界；健康事项以正规医学评估为准。以上仅作传统文化参考。"
    }

    func display(title: String, original: String) -> String {
        switch title {
        case "幸运颜色与数字": return colorsAndNumbers
        case "适合方位": return directions
        case "如何化解（破局调理）", "修心建议": return remedy
        default: return original
        }
    }
    func supplementTitle(_ i: Int) -> String {
        let element = Self.names[i]
        if xi.contains(i) { return "补\(element) · 喜用 ✓" }
        if ji.contains(i) { return "\(element) · 忌向 ×" }
        return "\(element) · 中性（可用）"
    }
    func supplementBody(_ i: Int, original: String) -> String {
        if xi.contains(i) { return original }
        if ji.contains(i) { return "不作为本盘补益建议。" }
        return "按日常需要选择，无须专门补益。"
    }
}

/// The stored record contains ratios in its summary and four normalized
/// control points per line. Old records do NOT store capture/confirmation
/// provenance, so a saved curve is never described as clinically measured or
/// independently confirmed against the original image.
struct V3PalmPosterData {
    static let lineNames = ["感情线", "智慧线", "生命线"]
    let palmType: String?
    let widthRatio: Double?
    let fingerRatio: Double?
    let lines: [[CGPoint]]

    init(record: PalmRecord) {
        let parts = record.summary.components(separatedBy: "；")
        func ratio(_ title: String) -> Double? {
            guard let part = parts.first(where: { $0.hasPrefix(title + " ") }),
                  let value = Double(part.dropFirst(title.count + 1).trimmingCharacters(in: .whitespacesAndNewlines)),
                  value.isFinite, value > 0 else { return nil }
            return value
        }
        widthRatio = ratio("掌宽/掌长")
        fingerRatio = ratio("食指/无名指")
        palmType = parts.count >= 3 && !(parts.first ?? "").isEmpty ? parts.first : nil
        let flat = record.linesFlat
        lines = (0..<3).map { index in
            let values = Array(flat.dropFirst(index * 8).prefix(8))
            guard values.count == 8, values.allSatisfy({ $0.isFinite && $0 >= 0 && $0 <= 1 }) else { return [] }
            return stride(from: 0, to: 8, by: 2).map { CGPoint(x: values[$0], y: values[$0 + 1]) }
        }
    }

    var hasMeasurements: Bool { palmType != nil && widthRatio != nil && fingerRatio != nil }
    var rows: [(String, String)] {
        var result: [(String, String)] = [
            ("掌型", palmType ?? "未记录"),
            ("掌宽 / 掌长", widthRatio.map { String(format: "%.2f", $0) } ?? "未记录"),
            ("食指 / 无名指", fingerRatio.map { String(format: "%.2f", $0) } ?? "未记录")
        ]
        for (index, points) in lines.enumerated() {
            let coordinates = points.map { String(format: "(%.2f, %.2f)", Double($0.x), Double($0.y)) }.joined(separator: " ")
            result.append((Self.lineNames[index] + "控制点", points.isEmpty ? "未记录 / 无效" : coordinates))
        }
        return result
    }
}

/// Renders the saved image and exactly the same smoothLinePoints interpolation
/// as the editing canvas, never a generated hand silhouette or invented lines.
struct V3PalmPosterEvidence: View {
    let record: PalmRecord
    let image: UIImage?
    private var data: V3PalmPosterData { V3PalmPosterData(record: record) }
    private let accent = Color(red: 0.604, green: 0.165, blue: 0.133)
    private let colors: [Color] = [Color(red: 0.95, green: 0.22, blue: 0.24),
                                   Color(red: 0.16, green: 0.60, blue: 1),
                                   Color(red: 0.18, green: 0.83, blue: 0.39)]
    var body: some View {
        let evidence = data
        VStack(alignment: .leading, spacing: 10) {
            Text("手掌影像与三线描记").font(.system(size: 13, weight: .bold, design: .serif)).foregroundStyle(accent)
            if evidence.hasMeasurements, let image {
                FittedImage(image: image) { rect in
                    Canvas { context, _ in
                        for (index, points) in evidence.lines.enumerated() where !points.isEmpty {
                            var path = Path()
                            for (offset, pt) in smoothLinePoints(points).enumerated() {
                                let p = CGPoint(x: rect.minX + min(1, max(0, pt.x)) * rect.width,
                                                y: rect.minY + min(1, max(0, pt.y)) * rect.height)
                                if offset == 0 { path.move(to: p) } else { path.addLine(to: p) }
                            }
                            context.stroke(path, with: .color(.black.opacity(0.70)), lineWidth: 4)
                            context.stroke(path, with: .color(colors[index]), lineWidth: 2.5)
                            if let anchor = points.last {
                                let x = min(rect.maxX - 9, max(rect.minX + 9, rect.minX + anchor.x * rect.width))
                                let y = min(rect.maxY - 9, max(rect.minY + 9, rect.minY + anchor.y * rect.height))
                                let center = CGPoint(x: x, y: y)
                                context.fill(Path(ellipseIn: CGRect(x: x-8, y: y-8, width: 16, height: 16)), with: .color(.black.opacity(0.85)))
                                context.draw(Text(String(index + 1)).font(.system(size: 10, weight: .bold)).foregroundColor(.white), at: center)
                            }
                        }
                    }
                }
                .frame(width: 444, height: 320)
                .background(Color.black.opacity(0.07))
                .clipShape(RoundedRectangle(cornerRadius: 8))
                Text("档案保存照片与控制点重绘。旧记录未保存贴合确认状态，请对照原图核查；不把自动落位视为已确认掌纹。")
                    .font(.system(size: 10.5)).fixedSize(horizontal: false, vertical: true)
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    Text("暂无可核验的手掌测量影像").font(.system(size: 14, weight: .semibold))
                    Text("原照片或实际掌型比例缺失。不展示来源无法核实的示意线图。请重新拍摄掌心，完成三线贴合与修正，保存测量记录后再导出。")
                        .font(.system(size: 12)).fixedSize(horizontal: false, vertical: true)
                }.padding(15).frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.black.opacity(0.04), in: RoundedRectangle(cornerRadius: 8))
            }
            HStack(spacing: 14) {
                ForEach(0..<3, id: \.self) { index in
                    HStack(spacing: 4) {
                        Circle().fill(colors[index]).frame(width: 8, height: 8)
                        Text("\(index+1) \(V3PalmPosterData.lineNames[index])").font(.system(size: 11, weight: .semibold))
                    }
                }
            }
            Text("测量数据").font(.system(size: 13, weight: .bold, design: .serif)).foregroundStyle(accent)
            ForEach(Array(evidence.rows.enumerated()), id: \.offset) { _, row in
                HStack(alignment: .top, spacing: 10) {
                    Text(row.0).font(.system(size: 11.5, weight: .medium)).frame(width: 92, alignment: .leading)
                    Text(row.1).font(.system(size: 11.5)).monospacedDigit()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                }.padding(.vertical, 3)
                Divider()
            }
            Text("比例为保存的无量纲数值；控制点为归一化图像坐标，不是掌纹实测长度。无来源数据一律标为未记录。")
                .font(.system(size: 10.5)).fixedSize(horizontal: false, vertical: true)
            if !evidence.hasMeasurements {
                Text("原记录摘要（未核验）：" + record.summary)
                    .font(.system(size: 10.5)).fixedSize(horizontal: false, vertical: true)
            }
        }
        .foregroundStyle(Color(red: 0.18, green: 0.165, blue: 0.15))
        .padding(.vertical, 10)
        .fixedSize(horizontal: false, vertical: true)
    }
}
