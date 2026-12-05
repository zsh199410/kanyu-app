import SwiftUI

// Candidate components for iOS 17+. No engine or model state is synthesized here.
// Names are prefixed so integration does not silently replace existing controls.
public enum XL11ButtonTone { case jade, paper, crimson
    fileprivate var colors: [Color] {
        switch self {
        case .jade: return [Color(red: 0.25, green: 0.45, blue: 0.33), Color(red: 0.07, green: 0.22, blue: 0.17)]
        case .paper: return [Color(red: 1, green: 0.96, blue: 0.84), Color(red: 0.85, green: 0.68, blue: 0.39)]
        case .crimson: return [Color(red: 0.72, green: 0.24, blue: 0.17), Color(red: 0.42, green: 0.10, blue: 0.10)]
        }
    }
    fileprivate var ink: Color { self == .paper ? Color(red: 0.22, green: 0.14, blue: 0.09) : Color(red: 1, green: 0.95, blue: 0.79) }
}

public struct XL11GildedButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    public var tone: XL11ButtonTone
    public var ornate: Bool
    public init(tone: XL11ButtonTone = .jade, ornate: Bool = false) { self.tone = tone; self.ornate = ornate }
    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.subheadline, design: .default).weight(.semibold))
            .foregroundStyle(tone.ink)
            .padding(.horizontal, 16).padding(.vertical, 9)
            .frame(minHeight: 44)
            .background {
                Capsule().fill(LinearGradient(colors: tone.colors, startPoint: .top, endPoint: .bottom))
                    .overlay { Capsule().strokeBorder(LinearGradient(colors: [.white.opacity(0.85), Color(red: 0.78, green: 0.53, blue: 0.22), .white.opacity(0.55)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: ornate ? 2 : 1) }
                    .overlay { Capsule().inset(by: 3).strokeBorder(.white.opacity(0.28), lineWidth: 0.5) }
            }
            .opacity(enabled ? (configuration.isPressed ? 0.78 : 1) : 0.45)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.985 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

public struct XL11StrengthBar: View {
    public var fraction: Double?
    public var title: String
    public init(fraction: Double?, title: String) { self.fraction = fraction; self.title = title }
    private var valid: Double? { guard let fraction, fraction.isFinite, (0...1).contains(fraction) else { return nil }; return fraction }
    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.subheadline)
            if let valid {
                ProgressView(value: valid).tint(Color(red: 0.16, green: 0.42, blue: 0.28))
                    .accessibilityLabel(Text(title)).accessibilityValue(Text(valid, format: .percent.precision(.fractionLength(0))))
            } else { Text("待确认").font(.caption).foregroundStyle(.secondary) }
        }
    }
}

public struct XL11ElementCenter: View {
    public var label: String
    public init(label: String) { self.label = label }
    public var body: some View {
        ZStack {
            Circle().fill(LinearGradient(colors: [Color(red: 0.98, green: 0.90, blue: 0.70), Color(red: 0.78, green: 0.53, blue: 0.22)], startPoint: .topLeading, endPoint: .bottomTrailing))
            Circle().strokeBorder(.white.opacity(0.7), lineWidth: 1)
            Text(label).font(.system(.headline, design: .serif)).foregroundStyle(Color(red: 0.25, green: 0.17, blue: 0.10)).minimumScaleFactor(0.75).padding(7)
        }.accessibilityLabel(Text(label))
    }
}

public enum XL11ModelGlyph {
    case download, upload, refresh, importFile, success, security, cloudDownload, cloudUpload, cloudSync
    public var symbol: String {
        switch self {
        case .download: return "arrow.down.circle"
        case .upload: return "arrow.up.circle"
        case .refresh: return "arrow.clockwise"
        case .importFile: return "square.and.arrow.down"
        case .success: return "checkmark.circle"
        case .security: return "lock.shield"
        case .cloudDownload: return "icloud.and.arrow.down"
        case .cloudUpload: return "icloud.and.arrow.up"
        case .cloudSync: return "arrow.triangle.2.circlepath"
        }
    }
}
public struct XL11ModelAction: View {
    public var title: String
    public var glyph: XL11ModelGlyph
    public var action: () -> Void
    public init(title: String, glyph: XL11ModelGlyph, action: @escaping () -> Void) { self.title = title; self.glyph = glyph; self.action = action }
    public var body: some View { Button(action: action) { Label(title, systemImage: glyph.symbol) }.buttonStyle(XL11GildedButtonStyle()) }
}
public struct XL11StarLabel: View {
    public var name: String
    public init(name: String) { self.name = name }
    public var body: some View { Label(name, systemImage: "sparkle").font(.subheadline).accessibilityLabel(Text(name)) }
}
