import SwiftUI

/// Visual-only controls. Selection is supplied by the product, never fabricated.
struct V3SegmentOption: Identifiable {
    let id: String
    let title: String
    var icon: String? = nil
}

struct V3SegmentRail: View {
    let options: [V3SegmentOption]
    @Binding var selection: String
    let module: V3Module
    var idPrefix = ""
    @Environment(\.dynamicTypeSize) private var typeSize
    var body: some View {
        if typeSize.isAccessibilitySize {
            VStack(spacing: 5) { ForEach(options) { option in button(option) } }
        } else {
            ScrollView(.horizontal) {
                HStack(spacing: 3) { ForEach(options) { option in button(option) } }
                    .padding(3)
            }
            .scrollIndicators(.hidden)
            .background { V3CapsuleRailSurface(module: module) }
        }
    }
    private func button(_ option: V3SegmentOption) -> some View {
        Button { selection = option.id } label: {
            V3JadePill(title: option.title, symbol: option.icon, selected: selection == option.id, module: module)
                .fixedSize(horizontal: !typeSize.isAccessibilitySize, vertical: false)
                .contentShape(Rectangle())
        }.buttonStyle(.plain)
            .accessibilityIdentifier(idPrefix + option.id)
            .accessibilityAddTraits(selection == option.id ? .isSelected : [])
    }
}

struct V3DataChip: View {
    let title: String
    let value: String?
    var tint: Color
    @Environment(\.v3Module) private var module
    var body: some View {
        HStack(spacing: 4) {
            Text(title).font(.caption2)
            Text(value ?? "暂无").font(V5Typography.song(.subheadline, emphasis: true))
                .foregroundStyle(value == nil ? module.ink : tint)
        }.padding(.horizontal, 7).padding(.vertical, 5)
            .background(tint.opacity(0.09), in: RoundedRectangle(cornerRadius: 7))
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// A genuine supplied 0...1 measurement only. Missing or invalid measurements
/// display an explicit empty state instead of a fabricated 35%/86 points.
struct V3MeasuredBar: View {
    let title: String
    let fraction: Double?
    let explanation: String
    @Environment(\.v3Module) private var module
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private var valid: Double? {
        guard let fraction, fraction.isFinite, (0...1).contains(fraction) else { return nil }
        return fraction
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(V5Typography.song(.headline, emphasis: true))
            if let valid {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(module.gold.opacity(0.15))
                        Capsule().fill(V3OrnamentPalette.jade)
                            .frame(width: geo.size.width * valid)
                    }
                }.frame(height: 7)
                Text(String(format: "%.0f%%", valid * 100))
                    .font(.caption.monospacedDigit()).accessibilityLabel(String(format: "%.0f%%", valid * 100))
            } else {
                Text("暂无可验证数值").font(.caption)
            }
            Text(explanation).font(.caption2).fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct V3TimelineEntry: Identifiable {
    let id: String
    let title: String
    let detail: String
    let value: String
    var caption: String? = nil
}
struct V3TimelineRail: View {
    let entries: [V3TimelineEntry]
    @Binding var selected: String?
    var module: V3Module = .bazi
    @Environment(\.dynamicTypeSize) private var typeSize
    var body: some View {
        ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: 5) {
                ForEach(entries) { entry in
                    Button { selected = entry.id } label: {
                        VStack(spacing: 3) {
                            Text(entry.title).font(.caption)
                            Text(entry.detail).font(.caption2)
                            Text(entry.value).font(V5Typography.song(.title3, emphasis: true))
                            if let caption = entry.caption { Text(caption).font(.caption2) }
                        }
                        .padding(7).frame(minWidth: 68, minHeight: 64)
                        .background { V3GildedSurface(module: module, radius: 9) }
                        .overlay {
                            RoundedRectangle(cornerRadius: 9)
                                .strokeBorder(selected == entry.id ? module.gold : .clear, lineWidth: 1.2)
                        }
                    }.buttonStyle(.plain)
                        .accessibilityAddTraits(selected == entry.id ? .isSelected : [])
                }
            }
        }.scrollIndicators(.visible)
    }
}

struct V3AnalysisAction<Label: View>: View {
    let module: V3Module
    var prominent = false
    let action: () -> Void
    @ViewBuilder let label: () -> Label
    var body: some View {
        Button(action: action) {
            label().padding(8).frame(maxWidth: .infinity, minHeight: 48)
                .foregroundStyle(prominent ? .white : module.ink)
                .background {
                    if prominent {
                        Capsule().fill(V3OrnamentPalette.jade)
                    } else {
                        V3CapsuleRailSurface(module: module)
                    }
                }
                .contentShape(Capsule())
        }.buttonStyle(.plain)
    }
}

/// Compass ornament uses the actual heading only when supplied. The decorative
/// rings are not a sensor reading and do not imply a calibrated bearing.
struct V3CompassOrnament: View {
    let heading: Double?
    @Environment(\.v3Module) private var module
    private var bearing: Double? {
        guard let heading, heading.isFinite else { return nil }
        return (heading.truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360)
    }
    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            ZStack {
                Circle().fill(RadialGradient(colors: [
                    Color(rgb: 0xFAEBC7), Color(rgb: 0xCA9B4D)
                ], center: .center, startRadius: 0, endRadius: side / 2))
                V3Art(name: "R11_compass_dial_blank").frame(width: side, height: side)
                Canvas { ctx, size in
                    let r = min(size.width, size.height) / 2
                    let center = CGPoint(x: size.width/2, y: size.height/2)
                    for ratio in [CGFloat(0.97), 0.87, 0.74, 0.54, 0.28] {
                        let d = r * ratio
                        ctx.stroke(Path(ellipseIn: CGRect(x: center.x-d, y: center.y-d, width: d*2, height: d*2)),
                                   with: .color(Color(rgb: 0x85602B)), lineWidth: 0.8)
                    }
                    for i in 0..<72 {
                        let angle = Double(i) * .pi / 36
                        let start = r * (i % 6 == 0 ? 0.74 : 0.81)
                        var path = Path()
                        path.move(to: CGPoint(x: center.x + start * CGFloat(cos(angle)), y: center.y + start * CGFloat(sin(angle))))
                        path.addLine(to: CGPoint(x: center.x + r*0.87*CGFloat(cos(angle)), y: center.y + r*0.87*CGFloat(sin(angle))))
                        ctx.stroke(path, with: .color(Color(rgb: 0x85602B)), lineWidth: 0.65)
                    }
                }.accessibilityHidden(true)
                if let bearing {
                    V3Art(name: "R12_compass_needle")
                        .frame(width: side * 0.26, height: side * 0.64)
                        .rotationEffect(.degrees(bearing))
                        .accessibilityHidden(true)
                    Circle().fill(V3OrnamentPalette.paleGold).frame(width: 5, height: 5)
                } else {
                    Text("待确认").font(.caption2.weight(.semibold))
                        .foregroundStyle(Color(rgb: 0x64451E))
                }
            }.frame(width: side, height: side)
                .position(x: geo.size.width/2, y: geo.size.height/2)
        }.aspectRatio(1, contentMode: .fit)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(bearing.map { "已提供朝向 " + String(format: "%.0f°", $0) } ?? "装饰罗盘，朝向待确认")
    }
}

/// Supports real observation cards with an explicit absent-data state.
struct V3IllustratedObservation: Identifiable {
    let id: String
    let title: String
    let description: String
    var art: String? = nil
}
struct V3ObservationCarousel: View {
    let entries: [V3IllustratedObservation]
    let module: V3Module
    @Binding var selection: Int
    @Environment(\.dynamicTypeSize) private var typeSize
    var body: some View {
        if entries.isEmpty {
            Text("尚无可验证观察资料").font(.caption)
        } else {
            let index = min(max(selection, 0), entries.count - 1)
            let item = entries[index]
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(item.title).font(V5Typography.song(.headline, emphasis: true))
                    Spacer()
                    Button { selection = max(index - 1, 0) } label: {
                        Image(systemName: "chevron.left").frame(width: 44, height: 44)
                    }.disabled(index == 0).accessibilityLabel("上一项")
                    Text("\(index+1)/\(entries.count)").font(.caption.monospacedDigit())
                    Button { selection = min(index + 1, entries.count - 1) } label: {
                        Image(systemName: "chevron.right").frame(width: 44, height: 44)
                    }.disabled(index == entries.count - 1).accessibilityLabel("下一项")
                }
                if let art = item.art, !typeSize.isAccessibilitySize {
                    V3VisualPair(leadingRatio: 0.46) {
                        V3Art(name: art).frame(height: 100).accessibilityHidden(true)
                    } trailing: {
                        Text(item.description).font(.caption).fixedSize(horizontal: false, vertical: true)
                    }
                } else {
                    Text(item.description).font(.body)
                }
            }
        }
    }
}
