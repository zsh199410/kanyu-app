import Foundation

struct HeadingReading: Identifiable, Codable {
    var id = UUID()
    var pointName: String         // 测点名，如 大门外朝外
    var magnetic: Double          // 磁北方位角
    var trueNorth: Double         // 真北方位角
    var mountain: String          // 二十四山
    var palace: String            // 八卦宫
    var timestamp = Date()
    var latitude: Double?
    var longitude: Double?
    var headingAccuracy: Double = -1
    var tiltDegrees: Double = -1   // 记录时手机倾斜角（放平采样，越小越可信）
    var sampleSpread: Double = -1  // 采样集中度 R（0–1，越接近 1 读数越稳）
}

