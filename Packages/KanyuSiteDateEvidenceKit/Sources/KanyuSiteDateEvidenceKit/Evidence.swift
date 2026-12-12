import Foundation

public enum SiteEvidence {
    public enum Failure: Error { case invalidHeading, invalidChart }
    public struct Heading {
        public let mean: Double
        public let concentration: Double
        public let maxDeviation: Double
        public let mountain: String
        public let opposingMountain: String
    }
    public struct Palace: Equatable {
        public let name: String
        public let base: Int
        public let mountain: Int
        public let facing: Int
        public let annual: Int
    }
    // Native compass functions are injected; no new magnetic correction or sector rules.
    public static func heading(_ samples: [Double], circular: ([Double]) -> (Double, Double), mountain: (Double) -> String) throws -> Heading {
        guard !samples.isEmpty, samples.allSatisfy({ $0.isFinite && (0..<360).contains($0) }) else { throw Failure.invalidHeading }
        let (mean, r) = circular(samples)
        guard mean.isFinite, (0...360).contains(mean), r.isFinite, (0...1).contains(r), r > 0.000001 else { throw Failure.invalidHeading }
        let normalized = mean == 360 ? 0 : mean
        let deviation = samples.map { min(abs($0 - normalized), 360 - abs($0 - normalized)) }.max() ?? 0
        return Heading(mean: normalized, concentration: r, maxDeviation: deviation, mountain: mountain(normalized), opposingMountain: mountain((normalized + 180).truncatingRemainder(dividingBy: 360)))
    }
    public static func rows(base: [String: Int], mountain: [String: Int], facing: [String: Int], annual: [String: Int]) throws -> [Palace] {
        let order = ["巽", "离", "坤", "震", "中", "兑", "艮", "坎", "乾"]
        for layer in [base, mountain, facing, annual] {
            guard Set(layer.keys) == Set(order), Set(layer.values) == Set(1...9) else { throw Failure.invalidChart }
        }
        return order.map { Palace(name: $0, base: base[$0]!, mountain: mountain[$0]!, facing: facing[$0]!, annual: annual[$0]!) }
    }
}

public enum DateEvidence {
    public struct Candidate: Equatable {
        public let id: String
        public let date: Date
        public let yi: String
        public let ji: String
        public let nativeSpecial: Bool
        public init(id: String, date: Date, yi: String, ji: String, nativeSpecial: Bool) {
            self.id = id; self.date = date; self.yi = yi; self.ji = ji; self.nativeSpecial = nativeSpecial
        }
    }
    public struct Snapshot {
        public let event: String
        public let owner: UUID?
        public let receipt: String
        public let start: Date
        public let horizon: Int
        public let candidates: [Candidate]
        public init(event: String, owner: UUID?, receipt: String, start: Date, horizon: Int, candidates: [Candidate]) {
            self.event = event; self.owner = owner; self.receipt = receipt; self.start = start; self.horizon = horizon; self.candidates = candidates
        }
    }
    public enum Failure: Error { case invalidSnapshot, differentContext, unknownCandidate }
    public static func compare(_ snapshot: Snapshot, ids: [String], event: String, owner: UUID?, receipt: String) throws -> [Candidate] {
        guard snapshot.event == event, snapshot.owner == owner, snapshot.receipt == receipt else { throw Failure.differentContext }
        guard [7, 30, 90].contains(snapshot.horizon), !receipt.isEmpty, !event.isEmpty, snapshot.start.timeIntervalSince1970.isFinite else { throw Failure.invalidSnapshot }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 28800)!
        let start = calendar.startOfDay(for: snapshot.start)
        guard let end = calendar.date(byAdding: .day, value: snapshot.horizon, to: start), Set(snapshot.candidates.map(\.id)).count == snapshot.candidates.count, snapshot.candidates.allSatisfy({ !$0.id.isEmpty && $0.date >= start && $0.date < end }) else { throw Failure.invalidSnapshot }
        guard (2...4).contains(ids.count), Set(ids).count == ids.count else { throw Failure.unknownCandidate }
        return try ids.map { id in
            guard let candidate = snapshot.candidates.first(where: { $0.id == id }) else { throw Failure.unknownCandidate }
            return candidate
        }
    }
}
