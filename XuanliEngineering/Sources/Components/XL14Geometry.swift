import Foundation

// Pure display geometry; no astrology calculations or engine assumptions.
public enum XL14Geometry {
    public static func normalized(_ degrees: Double) -> Double? {
        guard degrees.isFinite else { return nil }
        let v = degrees.truncatingRemainder(dividingBy: 360)
        return v < 0 ? v + 360 : v == 0 ? 0 : v
    }
    public static func delta(from: Double, to: Double) -> Double? {
        guard let a = normalized(from), let b = normalized(to) else { return nil }
        let d = b - a
        return d > 180 ? d - 360 : d < -180 ? d + 360 : d
    }
    // Slot zero is north, increasing clockwise. Display order MUST be supplied by engine adapter.
    public static func sector(_ degrees: Double, count: Int, rotation: Double = 0) -> Int? {
        guard count > 0, count <= 360, let a = normalized(degrees), let r = normalized(rotation), let d = normalized(a - r + 180 / Double(count)) else { return nil }
        return min(count - 1, Int(d / (360 / Double(count))))
    }
    public static func center(index: Int, count: Int, rotation: Double = 0) -> Double? {
        guard count > 0, index >= 0, index < count else { return nil }
        return normalized(Double(index) * 360 / Double(count) + rotation)
    }
    public static func validSlots(_ ids: [String], count: Int) -> Bool {
        ids.count == count && Set(ids).count == count && ids.allSatisfy { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }
}
