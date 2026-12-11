import XCTest
@testable import Kanyu

final class AskConfidenceTests: XCTestCase {
    private func response(confidence: String? = nil, degraded: Bool = false, refused: Bool = false, answer: String = "这是一条尚未校验的回答") throws -> AskResponse {
        var json: [String: Any] = ["answer": answer, "degraded": degraded,
                                   "refused": refused, "model": "test", "facts": [], "caveats": []]
        if let confidence { json["confidence"] = confidence }
        return try JSONDecoder().decode(AskResponse.self, from: JSONSerialization.data(withJSONObject: json))
    }

    func testMissingOrUnknownConfidenceIsNotInventedAsHigh() throws {
        let values: [String?] = [nil, "", "百分之百"]
        for value in values {
            let result = try response(confidence: value)
            XCTAssertEqual(result.confidenceLabel, "未标注")
            XCTAssertFalse(result.confidenceDetail.contains("后校验通过"))
        }
    }

    func testAnswerWordingDoesNotInventServerVerification() throws {
        let result = try response(answer: "盘上无据")
        XCTAssertEqual(result.confidenceLabel, "未标注")
        XCTAssertFalse(result.confidenceDetail.contains("后校验通过"))
    }

    func testFailureFlagsTakePrecedenceOverConflictingServerHighLabel() throws {
        XCTAssertEqual(try response(confidence: "高", degraded: true).confidenceLabel, "降级")
        XCTAssertEqual(try response(confidence: "高", refused: true).confidenceLabel, "拒绝")
        XCTAssertEqual(try response(confidence: "中").confidenceLabel, "中")
    }
}

final class LocalAIContractTests: XCTestCase {
    func testSelectionIsOnlyOriginalWhitelistedFacts() {
        let f = LocalAIFact(id: "p", title: "四柱", value: "甲子")
        XCTAssertEqual(LocalAISelection.validate("[\"p\"]", facts: [f]), [f])
        XCTAssertEqual(LocalAISelection.validate("[]", facts: [f]), [])
        XCTAssertNil(LocalAISelection.validate("[\"other\"]", facts: [f]))
        XCTAssertNil(LocalAISelection.validate("[\"p\",\"p\"]", facts: [f]))
        XCTAssertNil(LocalAISelection.validate("预测断语", facts: [f]))
        XCTAssertNil(LocalAISelection.validate("[\"p\"] trailing", facts: [f]))
    }
    func testRequestGateRejectsABAAndStaleCompletion() {
        let a = UUID(), b = UUID()
        var gate = LocalAIRequestGate()
        let t1 = gate.begin(ownerID: a, snapshotID: UUID())
        let t2 = gate.begin(ownerID: b, snapshotID: UUID())
        let t3 = gate.begin(ownerID: a, snapshotID: UUID())
        XCTAssertFalse(gate.accepts(t1)); XCTAssertFalse(gate.accepts(t2))
        gate.finish(t1)
        XCTAssertTrue(gate.accepts(t3))
        gate.invalidate(ownerID: b)
        XCTAssertTrue(gate.accepts(t3))
        gate.invalidate(ownerID: a)
        XCTAssertFalse(gate.accepts(t3))
    }
    func testHistoryScopeLegacyAndCorruption() throws {
        let suite = "LocalAIContractTests." + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let history = LocalAIHistory(defaults: defaults)
        let a = UUID(), b = UUID()
        let old = Data("legacy".utf8)
        defaults.set(old, forKey: LocalAIHistory.legacyKey)
        let record = LocalAIHistoryRecord(id: UUID(), ownerID: a, question: "四柱", facts: [],
                                          capturedAt: Date(), rule: "test", source: "facts")
        try history.append(record, ownerID: a)
        try history.append(record, ownerID: a)
        XCTAssertEqual(try history.read(a), [record])
        XCTAssertTrue(try history.read(b).isEmpty)
        XCTAssertThrowsError(try history.append(record, ownerID: b))
        defaults.set("bad", forKey: LocalAIHistory.key(a))
        XCTAssertThrowsError(try history.append(record, ownerID: a))
        XCTAssertEqual(defaults.string(forKey: LocalAIHistory.key(a)), "bad")
        history.clear(a)
        XCTAssertTrue(try history.read(a).isEmpty)
        XCTAssertEqual(defaults.data(forKey: LocalAIHistory.legacyKey), old)
    }
}

final class LocalMultiFactSourceTests: XCTestCase {
    @MainActor
    func testAnnualFactsAndExplicitCoordinateBoundaries() throws {
        let p = Person(name: "合成样本", birthEpoch: 1_000_000_000, useLongitude: false)
        var input = LocalFactInput()
        input.scope = .fengshui
        input.year = "2026"
        let f = try XCTUnwrap(LocalMultiFactSource.snapshot(p, input: input))
        XCTAssertEqual(f.ownerID, p.id)
        XCTAssertEqual(f.facts.first(where: { $0.id == "center" })?.value, "1 · 一白")
        XCTAssertEqual(f.facts.count, 10)
        input.scope = .yunqi
        let y = try XCTUnwrap(LocalMultiFactSource.snapshot(p, input: input))
        XCTAssertEqual(y.facts.count, 10)
        XCTAssertEqual(y.facts.first(where: { $0.id == "sitian" })?.value, YunQiFacts.annual(year: 2026).sitian)
        input.year = "2101"
        XCTAssertNil(LocalMultiFactSource.snapshot(p, input: input))
        input.scope = .astro
        XCTAssertNil(LocalMultiFactSource.snapshot(p, input: input))
        XCTAssertNil(LocalMultiFactSource.coordinate("nan", maximum: 180))
        XCTAssertNil(LocalMultiFactSource.coordinate("181", maximum: 180))
        XCTAssertEqual(LocalMultiFactSource.coordinate("-180", maximum: 180), -180)
    }

    @MainActor
    func testBirthAndEventSourcesUseUniqueFactIDs() throws {
        let p = Person(name: "合成样本", birthEpoch: 1_000_000_000, useLongitude: false)
        var input = LocalFactInput()
        input.eventTime = Date(timeIntervalSince1970: 1_700_000_000)
        input.longitude = "120"
        input.latitude = "30"
        for scope in [LocalFactScope.bazi, .ziwei, .cross, .chenggu, .qimen, .meihua, .astro] {
            input.scope = scope
            let s = try XCTUnwrap(LocalMultiFactSource.snapshot(p, input: input), scope.rawValue)
            XCTAssertEqual(s.ownerID, p.id)
            XCTAssertFalse(s.facts.isEmpty)
            XCTAssertEqual(Set(s.facts.map(\.id)).count, s.facts.count)
        }
    }
}

final class LocalAIManualBackupTests: XCTestCase {
    func testScopedRoundTripAndConflictingUUIDRejected() throws {
        let suite = "LocalAIManualBackupTests." + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let history = LocalAIHistory(defaults: defaults)
        let backup = LocalAIBackup(defaults: defaults)
        let a = UUID(), b = UUID()
        let record = LocalAIHistoryRecord(id: UUID(), ownerID: a, question: "四柱", facts: [],
            capturedAt: Date(timeIntervalSince1970: 100), rule: "test", source: "test")
        let legacy = Data("old".utf8)
        defaults.set(legacy, forKey: LocalAIHistory.legacyKey)
        try history.append(record, ownerID: a)
        let exported = try XCTUnwrap(backup.export(owners: [a,b]))
        let snapshot = backup.snapshot()
        history.clear(a)
        try backup.merge(exported, owners: [a,b])
        try backup.merge(exported, owners: [a,b])
        XCTAssertEqual(try history.read(a), [record])
        XCTAssertTrue(try history.read(b).isEmpty)
        XCTAssertThrowsError(try backup.merge(exported, owners: [b]))
        let conflict = LocalAIHistoryRecord(id: record.id, ownerID: b, question: "其他", facts: [],
            capturedAt: record.capturedAt, rule: "test", source: "test")
        let data = try JSONEncoder().encode(LocalAIBackup.Archive(schemaVersion: 2, records: [conflict]))
        XCTAssertThrowsError(try backup.merge(data, owners: [a,b]))
        history.clear(a)
        backup.rollback(snapshot)
        XCTAssertEqual(try history.read(a), [record])
        XCTAssertEqual(defaults.data(forKey: LocalAIHistory.legacyKey), legacy)
    }
}
