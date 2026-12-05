import Foundation

struct XLRangeContract {
    static let chunk: Int64 = 4 * 1024 * 1024
    static let maximum: Int64 = 4_000_000_000
    static func validDigest(_ value: String) -> Bool {
        value.count == 64 && value.utf8.allSatisfy { (48...57).contains($0) || (97...102).contains($0) || (65...70).contains($0) }
    }
    static func strongETag(_ value: String?) -> String? {
        guard let value, value.utf8.count >= 2, value.utf8.count <= 512,
              value.first == "\"", value.last == "\"" else { return nil }
        let interior = value.utf8.dropFirst().dropLast()
        guard interior.allSatisfy({ $0 == 33 || (35...126).contains($0) }) else { return nil }
        return value
    }
    static func requestEnd(offset: Int64, total: Int64) -> Int64? {
        guard total > 4, total <= maximum, offset >= 0, offset < total else { return nil }
        return min(total - 1, offset + chunk - 1)
    }
    static func matches(_ raw: String?, start: Int64, end: Int64, total: Int64) -> Bool {
        guard let raw, start >= 0, end >= start, end < total, total <= maximum else { return false }
        return raw == "bytes \(start)-\(end)/\(total)"
    }
}
