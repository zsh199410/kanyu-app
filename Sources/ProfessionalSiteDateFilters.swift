import Foundation

struct ProfessionalFloorOrientation: Equatable {
    let sit: String
    let period: Int
    let year: Int
    let receipt: String
    // Internal context identity is not exported or sent to the model.
    var sourceIdentity: String? = nil
    var face: String {
        guard let i = CompassMath.mountains.firstIndex(of: sit) else { return "未定位" }
        return CompassMath.mountains[(i + 12) % 24]
    }
    var fullReceipt: String {
        receipt + " · 坐" + sit + "向" + face + " · \(period)运 · 流年\(year) · 原生下卦"
    }
}

enum ProfessionalSiteQuality {
    static func describe(accuracy: Double, spread: Double, tilt: Double) -> String {
        let a = accuracy.isFinite && accuracy >= 0 ? String(format: "精度 ±%.1f°", accuracy) : "精度未知"
        let r = spread.isFinite && (0...1).contains(spread) ? String(format: "集中度 %.2f", spread) : "集中度未知"
        let t = tilt.isFinite && tilt >= 0 ? String(format: "倾斜 %.1f°", tilt) : "倾斜未知"
        let caution = !accuracy.isFinite || accuracy < 0 || accuracy > 20 ||
            !spread.isFinite || !(0...1).contains(spread) || spread < 0.9 || !tilt.isFinite || tilt < 0
        return [a, r, t, caution ? "质量需复核，建议重测" : "保留原测量质量，不代表已校准"].joined(separator: " · ")
    }
}

enum ProfessionalDateFilter {
    static func matches(date: Date, nativeSpecial: Bool, yi: [String], ji: [String], event: String,
                        secondary: String, weekend: Bool, special: Bool, avoidJi: Bool) -> Bool {
        guard date.timeIntervalSince1970.isFinite, yi.contains(event) else { return false }
        if special && !nativeSpecial { return false }
        if avoidJi && ji.contains(event) { return false }
        if !secondary.isEmpty && (!yi.contains(secondary) || ji.contains(secondary)) { return false }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 28800)!
        if weekend && ![1, 7].contains(cal.component(.weekday, from: date)) { return false }
        return true
    }
}
