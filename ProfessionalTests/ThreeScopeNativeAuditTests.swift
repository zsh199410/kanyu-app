import XCTest
@testable import Kanyu

final class ThreeScopeNativeAuditTests: XCTestCase {
    @MainActor
    func testNativeSnapshotTopicCoverage() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 28800)!
        let birth = try XCTUnwrap(calendar.date(from: DateComponents(year: 1990, month: 8, day: 15, hour: 12)))
        let event = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 12, hour: 12)))
        let person = Person(name: "fixture", gender: "M", birthEpoch: birth.timeIntervalSince1970, useLongitude: false)
        let snap = try XCTUnwrap(ThreeScopeEvidence.build(person: person, event: event))
        var input = LocalFactInput(); input.scope = .cross
        let cross = try XCTUnwrap(LocalMultiFactSource.snapshot(person, input: input))
        XCTAssertEqual(cross.ownerID, person.id)
        func rows(_ facts: [LocalAIFact]) -> [ThreeTopicAnalysis.Fact] {
            facts.map { .init(id: $0.id, title: $0.title, value: $0.value) }
        }
        let b = try XCTUnwrap(snap.groups.first { $0.id == "bazi" })
        let z = try XCTUnwrap(snap.groups.first { $0.id == "ziwei" })
        let q = try XCTUnwrap(snap.groups.first { $0.id == "qimen" })
        for topic in ThreeTopicAnalysis.Topic.allCases {
            let sections = try XCTUnwrap(ThreeTopicAnalysis.organize(topic: topic,
                bazi: rows(b.facts), ziwei: rows(z.facts), qimen: rows(q.facts), cross: rows(cross.facts),
                palace: 3, receipts: ["bazi":b.receipt,"ziwei":z.receipt,"qimen":q.receipt,"cross":cross.rule]))
            let audit = ThreeScopeAudit.inspect(topic: topic, palace: 3, sections: sections)
            XCTAssertEqual(audit.map(\.id), ["bazi","ziwei","cross","qimen","scope"])
            XCTAssertEqual(audit[0].state, .present, topic.rawValue)
            XCTAssertEqual(audit[1].state, .present, topic.rawValue)
            XCTAssertEqual(audit[2].state, topic.crossTitle == nil ? .notApplicable : .present, topic.rawValue)
            XCTAssertEqual(audit[3].state, .present, topic.rawValue)
            XCTAssertEqual(audit[4].state, .separate, topic.rawValue)
        }
    }
}
