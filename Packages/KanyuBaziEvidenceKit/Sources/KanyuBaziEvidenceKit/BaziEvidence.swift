import Foundation

/// Organizes the existing engine output without redefining its calculation rules.
public enum BaziEvidence {
    public struct Input {
        public let pillars: [String]
        public let stemGods: [String]
        public let hiddenStems: [[String]]
        public let hiddenGods: [[String]]
        public let elementPercents: [Double]
        public init(pillars: [String], stemGods: [String], hiddenStems: [[String]], hiddenGods: [[String]], elementPercents: [Double]) {
            self.pillars = pillars; self.stemGods = stemGods; self.hiddenStems = hiddenStems
            self.hiddenGods = hiddenGods; self.elementPercents = elementPercents
        }
    }
    public enum Failure: Error, Equatable { case invalidShape, invalidPillar, invalidGod, invalidHiddenStem, invalidPercent }
    public struct Occurrence: Equatable {
        public let pillar: Int
        public let stem: String
        public let god: String
        public let hidden: Bool
    }
    public struct Count: Equatable {
        public let god: String
        public let visible: Int
        public let hidden: Int
        public let occurrences: [Occurrence]
        public var total: Int { visible + hidden }
    }
    public struct Pair: Equatable {
        public let first: Int
        public let second: Int
        public let branches: String
        public let relation: String?
    }
    public struct Result: Equatable {
        public let pillars: [String]
        public let dayStem: String
        public let counts: [Count]
        public let pairs: [Pair]
        public let elementPercents: [Double]
        public var totalOccurrences: Int { counts.reduce(0) { $0 + $1.total } }
    }
    private static let stems = Array("甲乙丙丁戊己庚辛壬癸")
    private static let branches = Array("子丑寅卯辰巳午未申酉戌亥")
    private static let gods = ["比肩", "劫财", "食神", "伤官", "偏财", "正财", "七杀", "正官", "偏印", "正印"]

    /// Inject the native relation lookup; never assign a new priority, score or prediction.
    public static func analyze(_ input: Input, relation: (Character, Character) -> String?) throws -> Result {
        guard input.pillars.count == 4, input.stemGods.count == 4,
              input.hiddenStems.count == 4, input.hiddenGods.count == 4,
              input.elementPercents.count == 5 else { throw Failure.invalidShape }
        let parsed = input.pillars.map(Array.init)
        for p in parsed {
            guard p.count == 2, let s = stems.firstIndex(of: p[0]), let b = branches.firstIndex(of: p[1]),
                  s % 2 == b % 2 else { throw Failure.invalidPillar }
        }
        guard input.stemGods[2] == "日主" else { throw Failure.invalidGod }
        guard input.elementPercents.allSatisfy({ $0.isFinite && (0...100).contains($0) }) else { throw Failure.invalidPercent }
        var all: [Occurrence] = []
        for i in 0..<4 {
            if i != 2 {
                let god = input.stemGods[i]
                guard gods.contains(god) else { throw Failure.invalidGod }
                all.append(Occurrence(pillar: i, stem: String(parsed[i][0]), god: god, hidden: false))
            }
            let hidden = input.hiddenStems[i]
            let labels = input.hiddenGods[i]
            guard (1...3).contains(hidden.count), hidden.count == labels.count,
                  Set(hidden).count == hidden.count else { throw Failure.invalidShape }
            for (stem, god) in zip(hidden, labels) {
                guard stem.count == 1, let c = stem.first, stems.contains(c) else { throw Failure.invalidHiddenStem }
                guard gods.contains(god) else { throw Failure.invalidGod }
                all.append(Occurrence(pillar: i, stem: stem, god: god, hidden: true))
            }
        }
        let counts = gods.map { god in
            let hits = all.filter { $0.god == god }
            return Count(god: god, visible: hits.filter { !$0.hidden }.count,
                         hidden: hits.filter { $0.hidden }.count, occurrences: hits)
        }
        var pairs: [Pair] = []
        for i in 0..<4 {
            for j in (i + 1)..<4 {
                let a = parsed[i][1], b = parsed[j][1]
                pairs.append(Pair(first: i, second: j, branches: String(a) + String(b), relation: relation(a, b)))
            }
        }
        return Result(pillars: input.pillars, dayStem: String(parsed[2][0]), counts: counts,
                      pairs: pairs, elementPercents: input.elementPercents)
    }
}
