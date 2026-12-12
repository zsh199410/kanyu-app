import XCTest
@testable import Kanyu

final class VerificationIsolationTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suiteName: String!

    override func setUp() {
        super.setUp()
        suiteName = "VerificationIsolationTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testSameTitleIsIsolatedAcrossPeopleAndPersistsForSamePerson() {
        VerifyStore.set("事业方向", ownerID: "person:A", true, defaults: defaults)

        XCTAssertEqual(VerifyStore.mark(for: "事业方向", ownerID: "person:A", defaults: defaults), true)
        XCTAssertNil(VerifyStore.mark(for: "事业方向", ownerID: "person:B", defaults: defaults))
        XCTAssertEqual(VerifyStore.verifiedCount(itemIDs: ["事业方向"], ownerID: "person:A", defaults: defaults), 1)
        XCTAssertEqual(VerifyStore.verifiedCount(itemIDs: ["事业方向"], ownerID: "person:B", defaults: defaults), 0)
    }

    func testLegacyMarksRemainUnassignedAndAreNotReadAsCurrentPerson() {
        defaults.set(["事业方向": true], forKey: VerifyStore.legacyKey)

        XCTAssertEqual(VerifyStore.legacyMarkCount(defaults: defaults), 1)
        XCTAssertNil(VerifyStore.mark(for: "事业方向", ownerID: "person:A", defaults: defaults))
    }

    func testUnboundChartCannotWriteGlobalMark() {
        VerifyStore.set("事业方向", ownerID: nil, true, defaults: defaults)

        XCTAssertNil(defaults.dictionary(forKey: VerifyStore.key))
    }
}

final class RecentToolHistoryIsolationTests: XCTestCase {
    private let a = UUID(uuidString: "aaaaaaaa-0000-4000-8000-000000000001")!
    private let b = UUID(uuidString: "bbbbbbbb-0000-4000-8000-000000000002")!
    private let ids: Set<String> = ["astro", "wealth", "ask", "yearly", "interpret", "compass", "poster", "reportcenter"]

    private func withStore(_ body: (UserDefaults, RecentToolHistory) -> Void) {
        let suite = "RecentToolHistoryIsolationTests." + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        body(defaults, RecentToolHistory(defaults: defaults, knownToolIDs: ids))
    }

    func testPersonAndGeneralScopesNeverReadLegacyOrEachOther() {
        withStore { defaults, history in
            defaults.set(["wealth", "astro"], forKey: "recentTools.v1")
            XCTAssertTrue(history.entries(ownerID: a).isEmpty)
            XCTAssertTrue(history.entries(ownerID: b).isEmpty)
            XCTAssertTrue(history.entries(ownerID: nil).isEmpty)
            history.record("astro", ownerID: a)
            history.record("wealth", ownerID: b)
            history.record("ask", ownerID: nil)
            XCTAssertEqual(history.entries(ownerID: a), ["astro"])
            XCTAssertEqual(history.entries(ownerID: b), ["wealth"])
            XCTAssertEqual(history.entries(ownerID: nil), ["ask"])
            XCTAssertEqual(defaults.stringArray(forKey: "recentTools.v1"), ["wealth", "astro"])
            XCTAssertEqual(RecentToolHistory(defaults: defaults, knownToolIDs: ids).entries(ownerID: a), ["astro"])
        }
    }

    func testForeignAndMalformedEntriesAreRejectedAndUUIDsNormalized() {
        withStore { defaults, history in
            history.record("person:" + b.uuidString, ownerID: a)
            history.record("person:" + a.uuidString, ownerID: nil)
            history.record("unknown", ownerID: a)
            XCTAssertTrue(history.entries(ownerID: a).isEmpty)
            XCTAssertTrue(history.entries(ownerID: nil).isEmpty)
            defaults.set(["person:" + b.uuidString, "unknown", "astro", "astro",
                          "person:" + a.uuidString.lowercased(), "person:" + a.uuidString],
                         forKey: RecentToolHistory.key(ownerID: a))
            XCTAssertEqual(history.entries(ownerID: a), ["astro", "person:" + a.uuidString])
            history.record("person:" + a.uuidString.lowercased(), ownerID: a)
            XCTAssertEqual(history.entries(ownerID: a), ["person:" + a.uuidString, "astro"])
            defaults.set("wrong-type", forKey: RecentToolHistory.key(ownerID: b))
            XCTAssertTrue(history.entries(ownerID: b).isEmpty)
            history.record("wealth", ownerID: b)
            XCTAssertEqual(history.entries(ownerID: b), ["wealth"])
        }
    }

    func testDeduplicationAndSixItemLimit() {
        withStore { _, history in
            for id in ["astro", "wealth", "ask", "yearly", "interpret", "compass", "poster"] {
                history.record(id, ownerID: a)
            }
            XCTAssertEqual(history.entries(ownerID: a), ["poster", "compass", "interpret", "yearly", "ask", "wealth"])
            history.record("ask", ownerID: a)
            XCTAssertEqual(history.entries(ownerID: a), ["ask", "poster", "compass", "interpret", "yearly", "wealth"])
        }
    }

    func testRemovalKeepsOtherScopesAndLegacy() {
        withStore { defaults, history in
            defaults.set(["ask"], forKey: "recentTools.v1")
            history.record("astro", ownerID: a)
            history.record("wealth", ownerID: b)
            history.record("poster", ownerID: nil)
            history.remove(personID: b)
            XCTAssertTrue(history.entries(ownerID: b).isEmpty)
            XCTAssertEqual(history.entries(ownerID: a), ["astro"])
            XCTAssertEqual(history.entries(ownerID: nil), ["poster"])
            XCTAssertEqual(defaults.stringArray(forKey: "recentTools.v1"), ["ask"])
        }
    }
}

/// D01 backup coverage; existing isolation tests above remain unchanged.
final class RecentToolBackupSafetyTests: XCTestCase {
    private let owner = UUID(uuidString: "aaaaaaaa-0000-4000-8000-000000000001")!

    private func withStore(_ body: (UserDefaults, RecentToolHistory) throws -> Void) rethrows {
        let suite = "RecentToolBackupSafetyTests." + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        try body(defaults, RecentToolHistory(defaults: defaults, knownToolIDs: ["astro", "ask"]))
    }

    func testRoundTripPreservesLegacyAndIndependentScopes() throws {
        try withStore { defaults, history in
            defaults.set(["unknown-old-tool", "person:unresolved"], forKey: "recentTools.v1")
            history.record("astro", ownerID: owner)
            history.record("ask", ownerID: nil)
            let data = try XCTUnwrap(history.backupData())
            history.rollbackBackup([:])
            try history.restoreBackup(data)
            XCTAssertEqual(history.entries(ownerID: owner), ["astro"])
            XCTAssertEqual(history.entries(ownerID: nil), ["ask"])
            XCTAssertEqual(defaults.stringArray(forKey: "recentTools.v1"), ["unknown-old-tool", "person:unresolved"])
            try history.restoreBackup(data)
            let restored = try XCTUnwrap(history.backupData())
            XCTAssertEqual(try JSONDecoder().decode([String: [String]].self, from: restored),
                           try JSONDecoder().decode([String: [String]].self, from: data))
        }
    }

    func testConflictingRestoreDoesNotPartiallyApplyOtherScopes() throws {
        try withStore { defaults, history in
            history.record("ask", ownerID: owner)
            let payload = [RecentToolHistory.key(ownerID: owner): ["astro"],
                           RecentToolHistory.key(ownerID: nil): ["ask"]]
            XCTAssertThrowsError(try history.restoreBackup(JSONEncoder().encode(payload)))
            XCTAssertEqual(history.entries(ownerID: owner), ["ask"])
            XCTAssertNil(defaults.object(forKey: RecentToolHistory.key(ownerID: nil)))
        }
    }

    func testForeignOwnerMalformedScopesUnknownToolsAndDuplicatesAreRejected() throws {
        try withStore { defaults, history in
            let other = UUID(uuidString: "bbbbbbbb-0000-4000-8000-000000000002")!
            let invalid: [[String: [String]]] = [
                ["recentTools.v2.person.not-a-uuid": ["astro"]],
                ["recentTools.v2.person." + owner.uuidString: ["astro"]],
                [RecentToolHistory.key(ownerID: owner): ["person:" + other.uuidString]],
                [RecentToolHistory.key(ownerID: nil): ["person:" + owner.uuidString]],
                [RecentToolHistory.key(ownerID: owner): ["unknown-tool"]],
                [RecentToolHistory.key(ownerID: owner): ["astro", "astro"]],
                ["unrelated-setting": ["astro"]]
            ]
            for payload in invalid {
                XCTAssertThrowsError(try history.restoreBackup(JSONEncoder().encode(payload)))
                XCTAssertTrue(history.backupSnapshot().isEmpty)
            }
            XCTAssertNil(defaults.object(forKey: "unrelated-setting"))
        }
    }

    func testRollbackRestoresMalformedRawValuesAndRemovesNewScope() throws {
        try withStore { defaults, history in
            defaults.set("malformed-but-preserved", forKey: "recentTools.v1")
            let snapshot = history.backupSnapshot()
            let payload = [RecentToolHistory.key(ownerID: owner): ["astro"]]
            try history.restoreBackup(JSONEncoder().encode(payload))
            history.rollbackBackup(snapshot)
            XCTAssertEqual(defaults.string(forKey: "recentTools.v1"), "malformed-but-preserved")
            XCTAssertNil(defaults.object(forKey: RecentToolHistory.key(ownerID: owner)))
            XCTAssertThrowsError(try history.backupData())
        }
    }

    func testLegacyConflictDoesNotGuessOwnership() throws {
        try withStore { defaults, history in
            defaults.set(["old-local"], forKey: "recentTools.v1")
            let payload = ["recentTools.v1": ["old-imported"]]
            XCTAssertThrowsError(try history.restoreBackup(JSONEncoder().encode(payload)))
            XCTAssertEqual(defaults.stringArray(forKey: "recentTools.v1"), ["old-local"])
            XCTAssertTrue(history.entries(ownerID: owner).isEmpty)
        }
    }
}

extension RecentToolBackupSafetyTests {
    func testLaterRestoreFailureRollsBackImportedHistory() throws {
        try withStore { defaults, history in
            history.record("ask", ownerID: nil)
            let payload = [RecentToolHistory.key(ownerID: owner): ["astro"]]
            enum InjectedFailure: Error { case diskWrite }
            XCTAssertThrowsError(try BackupRestoreTransaction.perform(
                snapshot: { history.backupSnapshot() },
                apply: {
                    try history.restoreBackup(JSONEncoder().encode(payload))
                    throw InjectedFailure.diskWrite
                },
                rollback: { history.rollbackBackup($0) }
            ))
            XCTAssertEqual(history.entries(ownerID: nil), ["ask"])
            XCTAssertNil(defaults.object(forKey: RecentToolHistory.key(ownerID: owner)))
        }
    }
}
