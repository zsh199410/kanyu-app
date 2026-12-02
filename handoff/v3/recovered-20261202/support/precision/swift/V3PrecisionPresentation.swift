import SwiftUI

/// Reference-shaped presentation surfaces. Values must be provided by the real
/// current-owner data source. The component never calculates or invents results.
struct V3PrecisionFact: Identifiable {
    let id: String
    let label: String
    let value: String?
    var color: Color = .primary
}

struct V3PrecisionFacts: View {
    let facts: [V3PrecisionFact]
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.v3Module) private var module
    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: typeSize.isAccessibilitySize ? 1 : 2), spacing: 5) {
            ForEach(facts) { fact in
                HStack(spacing: 4) {
                    Text(fact.label).font(.caption2)
                    Spacer(minLength: 2)
                    Text(fact.value ?? "暂无数据").font(V5Typography.song(.caption, emphasis: true))
                        .foregroundStyle(fact.value == nil ? module.ink : fact.color)
                }.padding(6).frame(maxWidth: .infinity, alignment: .leading)
                    .background(module.gold.opacity(0.09), in: RoundedRectangle(cornerRadius: 8))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityElement(children: .combine)
            }
        }
    }
}

/// Header art and live text are separate layers; the reference is never used as
/// an entire page screenshot. The caller supplies the genuine asset image.
struct V3PrecisionMasthead: View {
    let module: V3Module
    let title: String
    let subtitle: String
    let art: Image?
    var emblem: Image? = nil
    var seal: String? = nil
    @Environment(\.dynamicTypeSize) private var typeSize
    var body: some View {
        VStack(spacing: 5) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 5) { emblemView; titleView; sealView }
                VStack(spacing: 4) { emblemView; titleView; sealView }
            }
            Text(subtitle).font(V5Typography.song(.caption)).multilineTextAlignment(.center)
            V3GoldRule(color: module.gold)
        }
        .padding(.vertical, 12).padding(.horizontal, 6)
        .frame(maxWidth: .infinity, minHeight: module == .home ? 80 : 98)
        .background(alignment: .bottom) {
            if !typeSize.isAccessibilitySize, let art {
                GeometryReader { geo in
                    art.resizable().scaledToFill().frame(width: geo.size.width, height: geo.size.height)
                        .clipped().allowsHitTesting(false).accessibilityHidden(true)
                }
            }
        }
        .foregroundStyle(module.ink)
    }
    @ViewBuilder private var emblemView: some View {
        if let emblem, !typeSize.isAccessibilitySize {
            emblem.resizable().scaledToFit().frame(width: 26, height: 26)
                .clipShape(RoundedRectangle(cornerRadius: 5)).accessibilityHidden(true)
        }
    }
    private var titleView: some View {
        Text(title).font(V5Typography.song(.title, emphasis: true)).multilineTextAlignment(.center)
            .accessibilityAddTraits(.isHeader)
    }
    @ViewBuilder private var sealView: some View {
        if let seal { V3Seal(title: seal, vertical: module != .home) }
    }
}

/// All actions must be real closures, including disabled/pending state.
struct V3PrecisionAction: Identifiable {
    let id: String
    let title: String
    let symbol: String
    var primary = false
    var enabled = true
    let perform: () -> Void
}
struct V3PrecisionFooter: View {
    let actions: [V3PrecisionAction]
    let module: V3Module
    @Environment(\.dynamicTypeSize) private var typeSize
    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: typeSize.isAccessibilitySize ? 1 : max(1, min(actions.count, 3))), spacing: 5) {
            ForEach(actions) { action in
                Button(action: action.perform) {
                    V3JadePill(title: action.title, symbol: action.symbol, selected: action.primary, module: module)
                        .contentShape(Rectangle())
                }.buttonStyle(.plain).disabled(!action.enabled)
                    .accessibilityIdentifier(action.id)
            }
        }
    }
}

/// Presentation only. Bearing means the confirmed rotation of map north in
/// screen coordinates, clockwise from up. Unknown bearing shows no sectors.
/// The same fitted image rectangle is used for display, taps and overlays.
struct V3PrecisionPlanCanvas: View {
    let picture: Image
    let sourceSize: CGSize
    @Binding var center: CGPoint
    let northBearing: Double?
    let sectorCount: Int
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            GeometryReader { geo in
                let bounds = CGRect(origin: .zero, size: geo.size)
                if let rect = V3PrecisionGeometry.fit(image: sourceSize, in: bounds) {
                    ZStack {
                        picture.resizable().scaledToFit()
                            .frame(width: rect.width, height: rect.height)
                            .position(x: rect.midX, y: rect.midY)
                        Canvas { ctx, _ in
                            guard let c = V3PrecisionGeometry.displayed(center, in: rect) else { return }
                            if let bearing = V3PrecisionGeometry.bearing(northBearing), [8, 24].contains(sectorCount) {
                                var clipped = ctx
                                clipped.clip(to: Path(rect))
                                let radius = hypot(rect.width, rect.height)
                                for index in 0..<sectorCount {
                                    guard let a = V3PrecisionGeometry.screenAngle(bearing: bearing, index: index, count: sectorCount),
                                          let p = V3PrecisionGeometry.radialPoint(center: c, radius: radius, radians: a) else { continue }
                                    var ray = Path(); ray.move(to: c); ray.addLine(to: p)
                                    clipped.stroke(ray, with: .color(V3OrnamentPalette.antiqueGold), lineWidth: 0.8)
                                }
                                let ring = min(rect.width, rect.height) * 0.43
                                clipped.stroke(Path(ellipseIn: CGRect(x: c.x-ring, y: c.y-ring, width: ring*2, height: ring*2)), with: .color(V3OrnamentPalette.antiqueGold), lineWidth: 0.8)
                            }
                            ctx.fill(Path(ellipseIn: CGRect(x: c.x-3, y: c.y-3, width: 6, height: 6)), with: .color(V3OrnamentPalette.cinnabar))
                        }.allowsHitTesting(false).accessibilityHidden(true)
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { p in
                        if let normalized = V3PrecisionGeometry.normalized(p, in: rect) { center = normalized }
                    }
                    .accessibilityLabel("已导入的户型图")
                    .accessibilityHint("点击户型图内设置中心，或者使用下方滑杆")
                }
            }
            .aspectRatio(sourceSize.width > 0 && sourceSize.height > 0 ? sourceSize.width / sourceSize.height : 1, contentMode: .fit)
            if V3PrecisionGeometry.bearing(northBearing) == nil {
                Text("尚未确认户型图北向，暂不绘制方位扇区。").font(.caption)
            }
            Slider(value: Binding(get: { Double(center.x) }, set: { center.x = CGFloat($0) }), in: 0...1) { Text("中心横坐标") }
            Slider(value: Binding(get: { Double(center.y) }, set: { center.y = CGFloat($0) }), in: 0...1) { Text("中心纵坐标") }
        }
    }
}
