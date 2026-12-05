import SwiftUI

// iOS 17+ integration candidates; all state originates with the caller.
public struct XL12ElementSlice: Identifiable {
    public let id: String
    public let title: String
    public let value: Double
    public let color: Color
    public init(id: String, title: String, value: Double, color: Color) {
        self.id = id; self.title = title; self.value = value; self.color = color
    }
}
public struct XL12ElementRing: View {
    public let slices: [XL12ElementSlice]
    public let selected: String?
    public let onSelect: (String) -> Void
    public init(slices: [XL12ElementSlice], selected: String?, onSelect: @escaping (String) -> Void) {
        self.slices = slices; self.selected = selected; self.onSelect = onSelect
    }
    private var valid: Bool { slices.count == 5 && Set(slices.map(\.id)).count == 5 && slices.allSatisfy { $0.value.isFinite && $0.value >= 0 } && slices.map(\.value).reduce(0,+).isFinite && slices.map(\.value).reduce(0,+) > 0 }
    public var body: some View {
        if valid {
            let total = slices.map(\.value).reduce(0,+)
            VStack {
                ZStack {
                    ForEach(Array(slices.enumerated()), id: \.element.id) { i, s in
                        let start = slices.prefix(i).map(\.value).reduce(0,+) / total
                        let end = start + s.value / total
                        Circle().trim(from: CGFloat(start), to: CGFloat(min(1,end)))
                            .stroke(s.color, style: StrokeStyle(lineWidth: selected == s.id ? 17 : 13))
                            .rotationEffect(.degrees(-90))
                    }
                    Text("五行").font(.headline)
                }.aspectRatio(1, contentMode: .fit).padding(10).accessibilityHidden(true)
                ForEach(slices) { s in
                    Button { onSelect(s.id) } label: {
                        HStack { Circle().fill(s.color).frame(width: 12, height: 12); Text(s.title); Spacer(); Text(s.value / total, format: .percent.precision(.fractionLength(1))) }.frame(minHeight: 44)
                    }.buttonStyle(.plain).accessibilityAddTraits(selected == s.id ? .isSelected : [])
                }
            }
        } else { Text("五行数据待确认").foregroundStyle(.secondary) }
    }
}
public struct XL12PalaceCell: Identifiable {
    public let id: String
    public let title: String
    public let detail: String
    public init(id: String, title: String, detail: String) { self.id = id; self.title = title; self.detail = detail }
}
public struct XL12PalaceGrid: View {
    public let cells: [XL12PalaceCell]
    public let selected: String?
    public let onSelect: (String) -> Void
    public init(cells: [XL12PalaceCell], selected: String?, onSelect: @escaping (String) -> Void) { self.cells = cells; self.selected = selected; self.onSelect = onSelect }
    public var body: some View {
        if cells.count == 9 && Set(cells.map(\.id)).count == 9 {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 3), spacing: 4) {
                ForEach(cells) { cell in
                    Button { onSelect(cell.id) } label: {
                        VStack(spacing: 4) { Text(cell.title).font(.headline); Text(cell.detail).font(.caption).multilineTextAlignment(.center) }
                            .frame(maxWidth: .infinity, minHeight: 64).padding(4)
                            .background(RoundedRectangle(cornerRadius: 9).fill(selected == cell.id ? Color.yellow.opacity(0.24) : Color.white.opacity(0.08)))
                            .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(Color.orange.opacity(0.6)))
                    }.buttonStyle(.plain).accessibilityAddTraits(selected == cell.id ? .isSelected : [])
                }
            }
        } else { Text("九宫数据待确认").foregroundStyle(.secondary) }
    }
}
public struct XL12CompassNeedle: View {
    public let heading: Double?
    public let needleAsset: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    public init(heading: Double?, needleAsset: String) { self.heading = heading; self.needleAsset = needleAsset }
    public var body: some View {
        if let heading, heading.isFinite, heading >= 0, heading < 360 {
            Image(needleAsset).resizable().scaledToFit().rotationEffect(.degrees(heading))
                .animation(reduceMotion ? nil : .easeOut(duration: 0.15), value: heading)
                .accessibilityLabel(Text("朝向")) .accessibilityValue(Text(heading, format: .number.precision(.fractionLength(0))) + Text("°"))
        } else { Text("方向待确认").font(.caption) }
    }
}
public struct XL12ChecklistRow: View {
    public let title: String
    @Binding public var checked: Bool
    public init(title: String, checked: Binding<Bool>) { self.title = title; self._checked = checked }
    public var body: some View {
        Button { checked.toggle() } label: {
            HStack { Image(systemName: checked ? "checkmark.square.fill" : "square").foregroundStyle(checked ? Color.green : Color.secondary); Text(title); Spacer() }.frame(minHeight: 44)
        }.buttonStyle(.plain).accessibilityAddTraits(checked ? .isSelected : [])
    }
}
public struct XL12Assessment: View {
    public let score: Double?
    public init(score: Double?) { self.score = score }
    public var body: some View {
        if let score, score.isFinite, (0...100).contains(score) {
            VStack { Gauge(value: score, in: 0...100) { Text("综合评估") }.gaugeStyle(.accessoryCircularCapacity); Text(score, format: .number.precision(.fractionLength(0))) }
        } else { Text("综合评估待确认") }
    }
}
// Full-size native composition: the caller provides report text and optional approved art.
// Do not upscale thumbnail imagery; small ornaments are capped at their reviewed size.
public struct XL12ReportCover: View {
    public let title: String
    public let subtitle: String
    public let metadata: [String]
    public let accent: Color
    public let approvedOrnament: String?
    public let maxOrnamentSize: CGFloat
    public init(title: String, subtitle: String, metadata: [String], accent: Color, approvedOrnament: String? = nil, maxOrnamentSize: CGFloat = 0) { self.title = title; self.subtitle = subtitle; self.metadata = metadata; self.accent = accent; self.approvedOrnament = approvedOrnament; self.maxOrnamentSize = maxOrnamentSize }
    public var body: some View {
        VStack(spacing: 18) {
            Spacer(minLength: 0)
            if let approvedOrnament, maxOrnamentSize.isFinite, maxOrnamentSize > 0 {
                Image(approvedOrnament).resizable().scaledToFit().frame(width: maxOrnamentSize, height: maxOrnamentSize).accessibilityHidden(true)
            }
            Text(title).font(.system(.largeTitle, design: .serif).weight(.bold)).multilineTextAlignment(.center)
            Text(subtitle).font(.title3).multilineTextAlignment(.center)
            Rectangle().fill(accent).frame(height: 1).padding(.horizontal, 24)
            ForEach(Array(metadata.enumerated()), id: \.offset) { _, line in Text(line).font(.body).multilineTextAlignment(.center) }
            Spacer(minLength: 0)
        }.padding(28).foregroundStyle(accent).frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(red: 0.98, green: 0.95, blue: 0.87))
            .overlay(Rectangle().strokeBorder(accent.opacity(0.7), lineWidth: 2).padding(12).allowsHitTesting(false))
            .overlay(Rectangle().strokeBorder(accent.opacity(0.45), lineWidth: 1).padding(18).allowsHitTesting(false))
    }
}
