import SwiftUI

public struct XL14ZiweiSlot: Identifiable {
    public let id: String; public let title: String; public let mainStars: [String]; public let minorStars: [String]
    public init(id: String, title: String, mainStars: [String], minorStars: [String]) { self.id = id; self.title = title; self.mainStars = mainStars; self.minorStars = minorStars }
}
private struct XL14Wedge: Shape {
    let start: Double; let end: Double; let inner: CGFloat
    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY), r = min(rect.width, rect.height) / 2
        var p = Path(); p.addArc(center: c, radius: r, startAngle: .degrees(start), endAngle: .degrees(end), clockwise: false)
        p.addLine(to: CGPoint(x: c.x + r * inner * CGFloat(cos(end * .pi / 180)), y: c.y + r * inner * CGFloat(sin(end * .pi / 180))))
        p.addArc(center: c, radius: r * inner, startAngle: .degrees(end), endAngle: .degrees(start), clockwise: true); p.closeSubpath(); return p
    }
}
public struct XL14ZiweiWheel: View {
    let slots: [XL14ZiweiSlot]; let centerArt: String?; @Binding var selected: String?; let haptics: Bool; let showMajorStars: Bool
    @State private var rotation: Double = 0
    @GestureState private var dragRotation: Double = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    public init(slots: [XL14ZiweiSlot], centerArt: String?, selected: Binding<String?>, haptics: Bool = true, showMajorStars: Bool = false) { self.slots = slots; self.centerArt = centerArt; self._selected = selected; self.haptics = haptics; self.showMajorStars = showMajorStars }
    public var body: some View {
        if XL14Geometry.validSlots(slots.map(\.id), count: 12) {
            VStack(spacing: 10) {
                if !typeSize.isAccessibilitySize {
                    GeometryReader { g in
                        let side = min(g.size.width,g.size.height), angle = rotation + dragRotation
                        ZStack {
                            if let centerArt {
                                if showMajorStars {
                                    Image(centerArt).resizable().scaledToFill()
                                        .frame(width: side * 0.46, height: side * 0.46)
                                        .clipShape(Circle())
                                        .overlay { Circle().strokeBorder(XL14Palette.gold.opacity(0.65),lineWidth:0.8) }
                                        .accessibilityHidden(true)
                                } else {
                                    Image(centerArt).resizable().scaledToFit().frame(width: side * 0.46, height: side * 0.46).accessibilityHidden(true)
                                }
                            }
                            ForEach(Array(slots.enumerated()), id: \.element.id) { i, slot in
                                let mid = Double(i) * 30 - 90 + angle
                                let w = XL14Wedge(start: mid - 14.6, end: mid + 14.6, inner: 0.49)
                                w.fill(slot.id == selected ? XL14Palette.gold.opacity(0.40) : Color.purple.opacity(0.19)).overlay { w.stroke(XL14Palette.gold.opacity(0.65), lineWidth: 0.8) }
                                Group {
                                    if showMajorStars {
                                        VStack(spacing:2) {
                                            Text(slot.title).font(.system(size:max(8,side*0.029),weight:.semibold))
                                                .foregroundStyle(XL14Palette.ivory)
                                                .lineLimit(1).minimumScaleFactor(0.65)
                                            // Read the actual engine star string; no localization or alias lookup.
                                            ForEach(Array((slot.mainStars.isEmpty ? ["无主星"] : slot.mainStars).enumerated()),id:\.offset) { _, raw in
                                                Text(verbatim:raw.components(separatedBy:"·").first ?? raw)
                                                    .font(.system(size:max(10,side*0.032),weight:.semibold))
                                                    .foregroundStyle(XL14Palette.gold)
                                                    .lineLimit(1).minimumScaleFactor(0.85)
                                            }
                                        }.multilineTextAlignment(.center)
                                         .environment(\.locale,Locale(identifier:"zh_Hans_CN"))
                                         .frame(width:side*0.19,height:side*0.16)
                                    } else {
                                        Text(slot.title).font(.caption2.weight(.semibold)).foregroundStyle(XL14Palette.ivory).lineLimit(1)
                                    }
                                }.position(x: side/2 + side*(showMajorStars ? 0.375 : 0.365)*CGFloat(cos(mid * .pi/180)), y: side/2 + side*(showMajorStars ? 0.375 : 0.365)*CGFloat(sin(mid * .pi/180)))
                            }
                        }.frame(width: side, height: side).contentShape(Circle())
                            .gesture(SpatialTapGesture().onEnded { v in let dx = Double(v.location.x-side/2), dy = Double(v.location.y-side/2); guard hypot(dx,dy) >= Double(side)*0.245, hypot(dx,dy) <= Double(side)*0.5 else { return }; if let i = XL14Geometry.sector(atan2(dy,dx)*180 / .pi + 90, count: 12, rotation: angle) { select(slots[i].id) } })
                            .simultaneousGesture(DragGesture(minimumDistance: 12).updating($dragRotation) { v, state, _ in state = Double(v.translation.width) * 0.65 }.onEnded { v in rotation = XL14Geometry.normalized(rotation + Double(v.translation.width)*0.65) ?? 0 })
                            .frame(maxWidth: .infinity, maxHeight: .infinity).accessibilityHidden(true)
                    }.aspectRatio(1, contentMode: .fit)
                }
                // Always provide accessible alternatives with real engine text.
                if showMajorStars {
                    ScrollView(.horizontal,showsIndicators:false) {
                        HStack {
                            ForEach(slots) { s in
                                XL14Action(s.title, symbol:"sparkle", page:.ziwei, selected:selected==s.id, haptics:false){select(s.id)}
                                    .accessibilityLabel(s.title+" 主星 "+(s.mainStars.isEmpty ? "无主星":s.mainStars.joined(separator:"、")))
                                    .accessibilityIdentifier("xl22.ziwei.palace."+s.id)
                            }
                        }
                    }
                } else {
                    ScrollView(.horizontal, showsIndicators: false) { HStack { ForEach(slots) { s in XL14Action(s.title, symbol: "sparkle", page: .ziwei, selected: selected == s.id, haptics: false) { select(s.id) } } } }
                }
                if let item = slots.first(where: { $0.id == selected }) { XL14Glass(page: .ziwei) { VStack(alignment: .leading, spacing: 5) { Text(item.title).font(.headline); Text(item.mainStars.isEmpty ? "主星暂无资料" : item.mainStars.joined(separator: " · ")); Text(item.minorStars.isEmpty ? "辅煞星暂无资料" : item.minorStars.joined(separator: " · ")).font(.subheadline) }.frame(maxWidth: .infinity, alignment: .leading) } }
            }
        } else { XL14Notice(title: "命盘待确认", message: "需要十二个有效宫位", icon: "sparkles", page: .ziwei) }
    }
    private func select(_ id: String) { XL14Feedback.select(haptics); withAnimation(reduceMotion ? nil : .easeOut(duration: 0.15)) { selected = id } }
}
public struct XL14QimenSlot: Identifiable {
    public let id: String; public let title: String; public let star: String?; public let door: String?; public let god: String?; public let stems: String?
    public init(id: String, title: String, star: String?, door: String?, god: String?, stems: String?) { self.id = id; self.title = title; self.star = star; self.door = door; self.god = god; self.stems = stems }
}
public struct XL14QimenGrid: View {
    let slots: [XL14QimenSlot]; @Binding var selected: String?
    @Environment(\.dynamicTypeSize) private var size
    public init(slots: [XL14QimenSlot], selected: Binding<String?>) { self.slots = slots; self._selected = selected }
    public var body: some View {
        if XL14Geometry.validSlots(slots.map(\.id), count: 9) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: size.isAccessibilitySize ? 1 : 3), spacing: 5) {
                ForEach(slots) { s in Button { selected = s.id } label: { XL14Glass(page: .qimen, radius: 9) { VStack(spacing: 3) { Text(s.title).font(.headline); Text(s.star ?? "—"); Text(s.door ?? "—"); Text(s.god ?? "—"); Text(s.stems ?? "—").font(.caption) }.frame(maxWidth: .infinity, minHeight: 64) }.overlay { RoundedRectangle(cornerRadius: 9).stroke(selected == s.id ? XL14Palette.gold : .clear, lineWidth: 2) } }.buttonStyle(.plain).accessibilityAddTraits(selected == s.id ? .isSelected : []) }
            }
        } else { XL14Notice(title: "九宫待确认", message: "需要九个有效宫位", icon: "square.grid.3x3", page: .qimen) }
    }
}
public enum XL14HeadingState { case unavailable, calibrating, ready(degrees: Double, accuracy: Double?) }
public struct XL14Compass: View {
    let state: XL14HeadingState; let dial: String; let needle: String; let calibrate: () -> Void
    @State private var unwrapped: Double?; @Environment(\.accessibilityReduceMotion) private var reduceMotion
    public init(state: XL14HeadingState, dial: String, needle: String, calibrate: @escaping () -> Void) { self.state = state; self.dial = dial; self.needle = needle; self.calibrate = calibrate }
    private var heading: Double? { if case .ready(let d, _) = state, d.isFinite, (0..<360).contains(d) { return d }; return nil }
    public var body: some View {
        VStack { ZStack { Image(dial).resizable().scaledToFit(); if heading != nil, let unwrapped { Image(needle).resizable().scaledToFit().rotationEffect(.degrees(unwrapped)) } }.accessibilityHidden(true)
            if let heading { Text(heading, format: .number.precision(.fractionLength(1))) + Text("°"); if case .ready(_, let accuracy) = state, let accuracy, accuracy.isFinite, accuracy >= 0 { Text("方向精度 ±\(accuracy, format: .number.precision(.fractionLength(1)))°").font(.caption) } } else { Text("方向待确认") }
            if case .calibrating = state { ProgressView("校准中") } else { XL14Action("校准", symbol: "location.north.line", page: .fengshui, action: calibrate) }
        }.onChange(of: heading, initial: true) { _, h in guard let h else { unwrapped = nil; return }; let target = unwrapped.map { $0 + (XL14Geometry.delta(from: $0, to: h) ?? 0) } ?? h; withAnimation(reduceMotion ? nil : .easeOut(duration: 0.12)) { unwrapped = target } }
    }
}
