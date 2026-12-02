import SwiftUI

// Native production components for the four owner-locked references.
// Pure presentation: no sample chart, fake result, engine or record mutation.
enum V3OrnamentPalette {
    static let jade = Color(rgb: 0x24574F)
    static let cinnabar = Color(rgb: 0x982F26)
    static let antiqueGold = Color(rgb: 0xB98B47)
    static let paleGold = Color(rgb: 0xF6D693)
    static let nightGold = Color(rgb: 0xF0CA80)
}

enum V3OrnamentKind {
    case paper, celestial, bronze
    init(module: V3Module) {
        switch module {
        case .ziwei: self = .celestial
        case .qimen: self = .bronze
        default: self = .paper
        }
    }
}

/// Deterministic, bounded Canvas decoration. No per-frame particle allocation.
struct V3CornerFiligree: View {
    var color: Color
    var body: some View {
        Canvas { ctx, size in
            let w = size.width, h = size.height
            let d = min(19, min(w, h) * 0.25)
            guard d > 0 else { return }
            for x in [CGFloat(1), -1] {
                for y in [CGFloat(1), -1] {
                    let origin = CGPoint(x: x > 0 ? 5 : w - 5, y: y > 0 ? 5 : h - 5)
                    func pt(_ a: CGFloat, _ b: CGFloat) -> CGPoint {
                        CGPoint(x: origin.x + x * a * d, y: origin.y + y * b * d)
                    }
                    var p = Path()
                    p.move(to: pt(0, 1))
                    p.addQuadCurve(to: pt(0.30, 0.30), control: pt(0, 0.25))
                    p.addQuadCurve(to: pt(1, 0), control: pt(0.25, 0))
                    p.move(to: pt(0.15, 0.9))
                    p.addQuadCurve(to: pt(0.46, 0.46), control: pt(0.15, 0.43))
                    p.addQuadCurve(to: pt(0.9, 0.15), control: pt(0.43, 0.15))
                    p.move(to: pt(0.32, 0.70))
                    p.addQuadCurve(to: pt(0.7, 0.32), control: pt(0.25, 0.25))
                    ctx.stroke(p, with: .color(color), style: StrokeStyle(lineWidth: 0.65, lineCap: .round))
                }
            }
        }.allowsHitTesting(false).accessibilityHidden(true)
    }
}

struct V3PaperGrain: View {
    var color: Color
    var body: some View {
        Canvas { ctx, size in
            guard size.width > 0, size.height > 0 else { return }
            // Fixed sequence gives stable appearance and screenshot comparison.
            for i in 0..<220 {
                let x = CGFloat((i * 197 + 37) % 997) / 997 * size.width
                let y = CGFloat((i * 331 + 89) % 991) / 991 * size.height
                let w = CGFloat(i % 4 + 1) * 0.32
                let rect = CGRect(x: x, y: y, width: w, height: 0.5)
                ctx.fill(Path(ellipseIn: rect), with: .color(color.opacity(0.12)))
            }
        }.allowsHitTesting(false).accessibilityHidden(true)
    }
}

struct V3GildedSurface: View {
    let module: V3Module
    var radius: CGFloat = 14
    var ornate = false
    @Environment(\.accessibilityReduceTransparency) private var reduce
    @Environment(\.colorSchemeContrast) private var contrast
    private var outline: RoundedRectangle { RoundedRectangle(cornerRadius: radius) }
    private var kind: V3OrnamentKind { V3OrnamentKind(module: module) }
    var body: some View {
        ZStack {
            outline.fill(module.surface)
            if !reduce && contrast != .increased {
                switch kind {
                case .paper:
                    outline.fill(LinearGradient(colors: [
                        module.ink.opacity(0.035), module.gold.opacity(0.035), module.gold.opacity(0.12)
                    ], startPoint: .topLeading, endPoint: .bottomTrailing))
                    V3PaperGrain(color: module.gold)
                    GeometryReader { geometry in
                        V3Art(name: "O10_paper_grain_tile", fill: true)
                            .frame(width: geometry.size.width, height: geometry.size.height)
                            .clipped().opacity(0.11)
                    }.allowsHitTesting(false).accessibilityHidden(true)
                case .celestial:
                    outline.fill(LinearGradient(colors: [
                        Color(rgb: 0x6554A0).opacity(0.44),
                        Color(rgb: 0x15122F).opacity(0.22),
                        Color(rgb: 0x7350B8).opacity(0.24)
                    ], startPoint: .topLeading, endPoint: .bottomTrailing))
                    outline.fill(RadialGradient(colors: [
                        Color(rgb: 0xB8A2FF).opacity(0.16), .clear
                    ], center: .topLeading, startRadius: 1, endRadius: 140))
                    GeometryReader { geometry in
                        V3Art(name: "O05_celestial_panel_blank", stretch: true)
                            .frame(width: geometry.size.width, height: geometry.size.height)
                            .clipped().opacity(0.20)
                    }.allowsHitTesting(false).accessibilityHidden(true)
                case .bronze:
                    outline.fill(LinearGradient(colors: [
                        Color(rgb: 0xA77A3B).opacity(0.16), .clear,
                        Color(rgb: 0x130B07).opacity(0.24)
                    ], startPoint: .topLeading, endPoint: .bottomTrailing))
                    GeometryReader { geometry in
                        V3Art(name: "O06_bronze_panel_blank", stretch: true)
                            .frame(width: geometry.size.width, height: geometry.size.height)
                            .clipped().opacity(0.20)
                    }.allowsHitTesting(false).accessibilityHidden(true)
                }
            }
            outline.strokeBorder(
                contrast == .increased ? module.ink : module.gold.opacity(module.dark ? 0.52 : 0.36),
                lineWidth: contrast == .increased ? 1.5 : 0.75
            )
            if ornate && !reduce && contrast != .increased {
                outline.inset(by: 2.5).stroke(module.gold.opacity(0.24), lineWidth: 0.5)
                V3CornerFiligree(color: module.gold.opacity(0.75))
                VStack {
                    HStack {
                        V3Art(name: "R07_cloud_corner_filigree").frame(width: 18, height: 18).opacity(0.55)
                        Spacer(minLength: 0)
                    }
                    Spacer(minLength: 0)
                }.padding(3)
            }
        }
        .clipShape(outline)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct V3Seal: View {
    let title: String
    var vertical = false
    @Environment(\.accessibilityReduceTransparency) private var reduce
    var body: some View {
        let lettering = vertical ? title.map(String.init).joined(separator: "\n") : title
        Text(lettering)
            .font(V5Typography.song(.caption2, emphasis: true))
            .foregroundStyle(Color.white)
            .multilineTextAlignment(.center)
            .padding(.horizontal, vertical ? 4 : 9)
            .padding(.vertical, vertical ? 5 : 3)
            .background {
                RoundedRectangle(cornerRadius: vertical ? 5 : 6)
                    .fill(V3OrnamentPalette.cinnabar)
                if vertical && !reduce {
                    V3Art(name: "O02_vermilion_seal_blank", stretch: true)
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: vertical ? 5 : 6)
                    .strokeBorder(V3OrnamentPalette.paleGold.opacity(0.75), lineWidth: 0.7)
                    .padding(1.5)
            }
            .shadow(color: reduce ? .clear : V3OrnamentPalette.cinnabar.opacity(0.18), radius: 1.5, y: 1)
            .accessibilityHidden(true)
    }
}

struct V3GoldRule: View {
    var color: Color
    var body: some View {
        HStack(spacing: 5) {
            Rectangle().fill(LinearGradient(colors: [.clear, color.opacity(0.85)], startPoint: .leading, endPoint: .trailing)).frame(height: 0.75)
            Image(systemName: "diamond").font(.system(size: 6, weight: .semibold))
            Rectangle().fill(LinearGradient(colors: [color.opacity(0.85), .clear], startPoint: .leading, endPoint: .trailing)).frame(height: 0.75)
        }.foregroundStyle(color).frame(height: 9).accessibilityHidden(true)
    }
}

struct V3JadePill: View {
    let title: String
    var symbol: String? = nil
    var selected = true
    var module: V3Module = .home
    @Environment(\.accessibilityReduceTransparency) private var reduce
    var body: some View {
        HStack(spacing: 4) {
            if let symbol { Image(systemName: symbol).accessibilityHidden(true) }
            Text(title).fixedSize(horizontal: false, vertical: true)
        }
        .font(V5Typography.song(.subheadline, emphasis: selected))
        .foregroundStyle(selected ? (module == .ziwei ? Color(rgb: 0x32200F) : .white) : module.ink)
        .padding(.horizontal, 9).frame(minHeight: 44)
        .frame(maxWidth: .infinity)
        .background {
            if selected {
                Capsule().fill(
                    LinearGradient(colors: module == .ziwei
                        ? [V3OrnamentPalette.paleGold, V3OrnamentPalette.antiqueGold]
                        : [V3OrnamentPalette.jade, Color(rgb: 0x123B3B)],
                        startPoint: .top, endPoint: .bottom))
            } else {
                Capsule().fill(module.surface)
            }
        }
        .overlay { Capsule().strokeBorder(module.gold.opacity(selected ? 0.9 : 0.4), lineWidth: 0.8) }
        .shadow(color: reduce || !selected ? .clear : module.gold.opacity(0.18), radius: 3, y: 1)
    }
}

struct V3CapsuleRailSurface: View {
    let module: V3Module
    @Environment(\.accessibilityReduceTransparency) private var reduce
    var body: some View {
        Capsule().fill(module.surface)
            .overlay {
                if !reduce {
                    Capsule().fill(LinearGradient(colors: [
                        module.gold.opacity(0.13), .clear, module.ink.opacity(0.05)
                    ], startPoint: .top, endPoint: .bottom))
                }
            }
            .overlay { Capsule().strokeBorder(module.gold.opacity(0.48), lineWidth: 0.8) }
            .shadow(color: reduce ? .clear : module.gold.opacity(0.16), radius: 5, y: 2)
            .allowsHitTesting(false).accessibilityHidden(true)
    }
}

struct V3RailSelection: View {
    let module: V3Module
    @Environment(\.accessibilityReduceTransparency) private var reduce
    var body: some View {
        Capsule().fill(module == .ziwei ? module.gold.opacity(0.26) : module.ink.opacity(0.10))
            .overlay {
                if module == .ziwei && !reduce {
                    Capsule().strokeBorder(module.gold.opacity(0.75), lineWidth: 1)
                        .shadow(color: module.gold.opacity(0.55), radius: 5)
                }
            }
            .padding(.horizontal, 3).padding(.vertical, 5)
            .allowsHitTesting(false).accessibilityHidden(true)
    }
}

struct V3CelestialRingDecoration: View {
    @Environment(\.accessibilityReduceTransparency) private var reduce
    var body: some View {
        Canvas { ctx, size in
            let r = min(size.width, size.height) / 2
            guard r > 0 else { return }
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let gold = V3OrnamentPalette.nightGold
            for ratio in [CGFloat(0.98), 0.94, 0.57, 0.53] {
                let rad = r * ratio
                let path = Path(ellipseIn: CGRect(x: c.x-rad, y: c.y-rad, width: rad*2, height: rad*2))
                ctx.stroke(path, with: .color(gold.opacity(0.75)), lineWidth: ratio > 0.9 ? 0.9 : 0.5)
            }
            for i in 0..<72 {
                let a = Double(i) * .pi / 36
                let start = r * (i % 6 == 0 ? 0.89 : 0.93)
                var p = Path()
                p.move(to: CGPoint(x: c.x + start * CGFloat(cos(a)), y: c.y + start * CGFloat(sin(a))))
                p.addLine(to: CGPoint(x: c.x + r * 0.96 * CGFloat(cos(a)), y: c.y + r * 0.96 * CGFloat(sin(a))))
                ctx.stroke(p, with: .color(gold.opacity(i % 6 == 0 ? 0.9 : 0.35)), lineWidth: 0.6)
            }
        }
        .shadow(color: reduce ? .clear : V3OrnamentPalette.nightGold.opacity(0.44), radius: 3)
        .allowsHitTesting(false).accessibilityHidden(true)
    }
}

struct V3CelestialSelection<S: Shape>: View {
    let shape: S
    let selected: Bool
    @Environment(\.accessibilityReduceTransparency) private var reduce
    var body: some View {
        ZStack {
            shape.fill(selected ? V3OrnamentPalette.antiqueGold.opacity(0.32) : .clear)
            shape.stroke(selected ? V3OrnamentPalette.paleGold : V3OrnamentPalette.nightGold.opacity(0.46),
                         lineWidth: selected ? 1.6 : 0.6)
            if selected && !reduce {
                shape.stroke(V3OrnamentPalette.paleGold.opacity(0.85), lineWidth: 1)
                    .shadow(color: V3OrnamentPalette.paleGold.opacity(0.8), radius: 4)
            }
        }.allowsHitTesting(false).accessibilityHidden(true)
    }
}

/// Connections are passed by the caller; the view invents no palace relationships.
struct V3RelationshipNode: Identifiable {
    let id: Int
    let title: String
    let subtitle: String
}
struct V3RelationshipDiagram: View {
    let nodes: [V3RelationshipNode]
    let edges: [(Int, Int)]
    let selected: Int
    let select: (Int) -> Void
    @Environment(\.dynamicTypeSize) private var typeSize
    var body: some View {
        if nodes.count == 4 && !typeSize.isAccessibilitySize {
            GeometryReader { geo in
                let w = geo.size.width, h = geo.size.height
                let points = [
                    CGPoint(x: w * 0.5, y: 28), CGPoint(x: w * 0.20, y: h * 0.5),
                    CGPoint(x: w * 0.80, y: h * 0.5), CGPoint(x: w * 0.5, y: h - 28)
                ]
                ZStack {
                    V3Art(name: "R14_relation_diamond").frame(width: 30, height: 30).opacity(0.5)
                    Path { p in
                        for edge in edges {
                            if let a = nodes.firstIndex(where: { $0.id == edge.0 }),
                               let b = nodes.firstIndex(where: { $0.id == edge.1 }) {
                                p.move(to: points[a]); p.addLine(to: points[b])
                            }
                        }
                    }.stroke(V3OrnamentPalette.nightGold.opacity(0.75), style: StrokeStyle(lineWidth: 0.8, dash: [4, 3]))
                        .allowsHitTesting(false).accessibilityHidden(true)
                    ForEach(Array(nodes.enumerated()), id: \.element.id) { index, node in
                        nodeButton(node).frame(width: min(92, w * 0.40)).position(points[index])
                    }
                }
            }.frame(height: 154)
        } else {
            VStack(spacing: 5) { ForEach(nodes) { node in nodeButton(node) } }
        }
    }
    private func nodeButton(_ node: V3RelationshipNode) -> some View {
        Button { select(node.id) } label: {
            VStack(spacing: 2) {
                Text(node.title).font(V5Typography.song(.caption, emphasis: true))
                Text(node.subtitle).font(.caption2).fixedSize(horizontal: false, vertical: true)
            }.padding(4).frame(maxWidth: .infinity, minHeight: 44)
                .background { V3GildedSurface(module: .ziwei, radius: 24) }
                .overlay { Capsule().strokeBorder(V3OrnamentPalette.nightGold.opacity(selected == node.id ? 0.9 : 0.3), lineWidth: 0.8) }
                .contentShape(Capsule())
        }.buttonStyle(.plain)
            .accessibilityAddTraits(selected == node.id ? .isSelected : [])
    }
}

struct V3IllustratedTile: View {
    let title: String
    let subtitle: String
    let art: String
    let module: V3Module
    var seal: String? = nil
    @Environment(\.dynamicTypeSize) private var typeSize
    var body: some View {
        HStack(alignment: .center, spacing: 5) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(V5Typography.song(.headline, emphasis: true))
                    .fixedSize(horizontal: false, vertical: true)
                Text(subtitle).font(.caption2).fixedSize(horizontal: false, vertical: true)
            }.layoutPriority(1)
            Spacer(minLength: 0)
            if !typeSize.isAccessibilitySize {
                V3Art(name: art).frame(width: 76, height: 82)
                    .overlay(alignment: .topTrailing) {
                        if let seal { V3Seal(title: seal, vertical: true) }
                    }
                    .accessibilityHidden(true)
            }
        }.frame(minHeight: 44).padding(8)
            .background { V3GildedSurface(module: module, ornate: true) }
    }
}

struct V3ToolTile: View {
    let title: String
    let symbol: String
    let module: V3Module
    @Environment(\.dynamicTypeSize) private var typeSize
    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: symbol).font(.system(size: 19, weight: .medium))
                .foregroundStyle(module.gold).accessibilityHidden(true)
            Text(title).font(V5Typography.song(.caption2, emphasis: true))
                .fixedSize(horizontal: false, vertical: true)
        }.padding(6).frame(minWidth: 46, minHeight: 48)
            .background { V3GildedSurface(module: module, radius: 11) }
    }
}

struct V3DataLine: View {
    let title: String
    let value: String?
    var symbol: String = "diamond"
    @Environment(\.v3Module) private var module
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 5) {
            Image(systemName: symbol).foregroundStyle(module.gold).accessibilityHidden(true)
            Text(title).font(.caption)
            Spacer(minLength: 3)
            Text(value ?? "待确认").font(.caption.weight(.semibold))
                .multilineTextAlignment(.trailing)
        }.fixedSize(horizontal: false, vertical: true)
    }
}
