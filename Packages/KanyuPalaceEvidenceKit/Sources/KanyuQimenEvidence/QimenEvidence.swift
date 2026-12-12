import Foundation

public enum QimenEvidence {
    public struct Palace: Equatable {
        public let number: Int
        public let ground: String
        public let heaven: String?
        public let star: String?
        public let door: String?
        public let god: String?
        public let hostedStar: String?
        public let hostedStem: String?
        public let flags: [String]
        public init(number: Int, ground: String, heaven: String?, star: String?, door: String?, god: String?, hostedStar: String?, hostedStem: String?, flags: [String]) {
            self.number = number; self.ground = ground; self.heaven = heaven; self.star = star; self.door = door; self.god = god; self.hostedStar = hostedStar; self.hostedStem = hostedStem; self.flags = flags
        }
    }
    public struct Snapshot {
        public let receipt: String
        public let ju: Int
        public let yang: Bool
        public let chief: Int
        public let envoy: Int
        public let palaces: [Palace]
        public init(receipt: String, ju: Int, yang: Bool, chief: Int, envoy: Int, palaces: [Palace]) { self.receipt = receipt; self.ju = ju; self.yang = yang; self.chief = chief; self.envoy = envoy; self.palaces = palaces }
    }
    public struct Delta: Equatable {
        public let palace: Int
        public let fields: [String]
    }
    public enum Failure: Error { case invalidSnapshot, invalidPalace, differentRules }
    private static func validated(_ s: Snapshot) throws -> [Palace] {
        let rows = s.palaces.sorted { $0.number < $1.number }
        guard !s.receipt.isEmpty, (1...9).contains(s.ju), (1...9).contains(s.chief), (1...9).contains(s.envoy), rows.map(\.number) == Array(1...9), rows.allSatisfy({ !$0.ground.isEmpty }) else { throw Failure.invalidSnapshot }
        let center = rows[4]
        guard center.heaven == nil, center.star == nil, center.door == nil, center.god == nil else { throw Failure.invalidPalace }
        return rows
    }
    public static func selected(_ snapshot: Snapshot, palace: Int) throws -> Palace {
        let rows = try validated(snapshot)
        guard (1...9).contains(palace) else { throw Failure.invalidPalace }
        return rows[palace - 1]
    }
    /// Receipt identifies calculation rules only. The caller supplies separate event timestamps.
    public static func compare(_ first: Snapshot, _ second: Snapshot) throws -> [Delta] {
        let a = try validated(first), b = try validated(second)
        guard first.receipt == second.receipt else { throw Failure.differentRules }
        return zip(a, b).map { x, y in
            var fields: [String] = []
            if x.ground != y.ground { fields.append("地盘干") }
            if x.heaven != y.heaven { fields.append("天盘干") }
            if x.star != y.star { fields.append("九星") }
            if x.door != y.door { fields.append("八门") }
            if x.god != y.god { fields.append("八神") }
            if x.hostedStar != y.hostedStar || x.hostedStem != y.hostedStem { fields.append("寄宫") }
            if Set(x.flags) != Set(y.flags) { fields.append("原生标记") }
            return Delta(palace: x.number, fields: fields)
        }
    }
}
