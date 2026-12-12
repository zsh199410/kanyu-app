import Foundation

public enum ZiweiEvidence {
    public struct Palace: Equatable {
        public let branch: Int
        public let name: String
        public let stem: String
        public let stars: [String]
        public let decadal: [Int]
        public init(branch: Int, name: String, stem: String, stars: [String], decadal: [Int]) {
            self.branch = branch; self.name = name; self.stem = stem; self.stars = stars; self.decadal = decadal
        }
    }
    public struct Flight: Equatable {
        public let kind: String
        public let star: String
        public let target: String
        public init(kind: String, star: String, target: String) { self.kind = kind; self.star = star; self.target = target }
    }
    public struct Result {
        public let focus: Palace
        public let opposite: Palace
        public let trines: [Palace]
        public let flights: [Flight]
        public let unresolved: [Flight]
        public let selfFlights: [Flight]
    }
    public enum Failure: Error { case invalidPalaces, invalidFocus, invalidFlight }
    public static func analyze(palaces: [Palace], focus: Int, fly: (Int) -> [Flight]) throws -> Result {
        guard palaces.count == 12, palaces.map(\.branch) == Array(0..<12), Set(palaces.map(\.name)).count == 12,
              palaces.allSatisfy({ !$0.name.isEmpty && $0.stem.count == 1 && ($0.decadal.isEmpty || ($0.decadal.count == 2 && $0.decadal[0] <= $0.decadal[1])) }) else { throw Failure.invalidPalaces }
        guard (0..<12).contains(focus) else { throw Failure.invalidFocus }
        let flights = fly(focus)
        let names = Set(palaces.map(\.name))
        guard flights.allSatisfy({ ["禄", "权", "科", "忌"].contains($0.kind) && !$0.star.isEmpty && ($0.target == "—" || names.contains($0.target)) }),
              Set(flights.map(\.kind)).count == flights.count else { throw Failure.invalidFlight }
        return Result(focus: palaces[focus], opposite: palaces[(focus + 6) % 12], trines: [palaces[(focus + 4) % 12], palaces[(focus + 8) % 12]], flights: flights, unresolved: flights.filter { $0.target == "—" }, selfFlights: flights.filter { $0.target == palaces[focus].name })
    }
}
