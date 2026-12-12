import Foundation

/// Image coordinates only. Metric results require a user-supplied reference length.
enum ProfessionalFloorMeasureMath {
    struct Point: Equatable {
        let x: Double
        let y: Double
        var valid: Bool { x.isFinite && y.isFinite && (0...1).contains(x) && (0...1).contains(y) }
    }
    static func pixels(_ a: Point, _ b: Point, width: Double, height: Double) -> Double? {
        guard a.valid, b.valid, width.isFinite, height.isFinite,
              width > 0, height > 0, width <= 100_000, height <= 100_000 else { return nil }
        let length = hypot((a.x - b.x) * width, (a.y - b.y) * height)
        return length.isFinite && length >= 2 ? length : nil
    }
    static func meters(reference: [Point], target: [Point], width: Double, height: Double, known: Double) -> Double? {
        guard reference.count == 2, target.count == 2, known.isFinite, (0.01...1000).contains(known),
              let r = pixels(reference[0], reference[1], width: width, height: height),
              let t = pixels(target[0], target[1], width: width, height: height),
              r >= 10 else { return nil }
        let result = t / r * known
        return result.isFinite && (0.0001...100_000).contains(result) ? result : nil
    }
}
