import XCTest
@testable import Kanyu

final class BackupIntegrityTests: XCTestCase {
    private var directory: URL!

    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("BackupIntegrityTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: directory)
        directory = nil
    }

    func testManifestRoundTripValidatesEveryFile() throws {
        try Data("people".utf8).write(to: directory.appendingPathComponent("people.json"))
        try Data("marks".utf8).write(to: directory.appendingPathComponent("verify-marks-v2.json"))

        try BackupIntegrity.writeManifest(in: directory, now: Date(timeIntervalSince1970: 1_700_000_000))
        let manifest = try XCTUnwrap(BackupIntegrity.validate(in: directory))

        XCTAssertEqual(manifest.schemaVersion, BackupIntegrity.currentSchemaVersion)
        XCTAssertEqual(manifest.files.map(\.name), ["people.json", "verify-marks-v2.json"])
    }

    func testTamperedFileStopsRestoreValidation() throws {
        let file = directory.appendingPathComponent("people.json")
        try Data("original".utf8).write(to: file)
        try BackupIntegrity.writeManifest(in: directory)
        try Data("tampered".utf8).write(to: file)

        XCTAssertThrowsError(try BackupIntegrity.validate(in: directory)) { error in
            XCTAssertEqual(error as? BackupIntegrityError, .checksumMismatch("people.json"))
        }
    }

    func testLegacyDirectoryWithoutManifestIsReportedAsUnverified() throws {
        try Data("legacy".utf8).write(to: directory.appendingPathComponent("people.json"))
        XCTAssertNil(try BackupIntegrity.validate(in: directory))
    }
    func testDuplicateManifestEntryRejected() throws {
        try Data("person".utf8).write(to: directory.appendingPathComponent("people.json"))
        try BackupIntegrity.writeManifest(in: directory)
        let url = directory.appendingPathComponent(BackupIntegrity.manifestName)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let original = try decoder.decode(BackupManifest.self, from: Data(contentsOf: url))
        let duplicate = BackupManifest(schemaVersion: original.schemaVersion, createdAt: original.createdAt,
                                       files: original.files + [original.files[0]])
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try encoder.encode(duplicate).write(to: url)
        XCTAssertThrowsError(try BackupIntegrity.validate(in: directory)) { error in
            XCTAssertEqual(error as? BackupIntegrityError, .duplicateName("people.json"))
        }
    }

    func testUnsupportedOldManifestSchemaRejected() throws {
        try Data("person".utf8).write(to: directory.appendingPathComponent("people.json"))
        try BackupIntegrity.writeManifest(in: directory)
        let url = directory.appendingPathComponent(BackupIntegrity.manifestName)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let original = try decoder.decode(BackupManifest.self, from: Data(contentsOf: url))
        let old = BackupManifest(schemaVersion: 1, createdAt: original.createdAt, files: original.files)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try encoder.encode(old).write(to: url)
        XCTAssertThrowsError(try BackupIntegrity.validate(in: directory)) { error in
            XCTAssertEqual(error as? BackupIntegrityError, .unsupportedVersion(1))
        }
    }

    func testManifestSymlinkIsNotAccepted() throws {
        let outside = FileManager.default.temporaryDirectory.appendingPathComponent("BackupOutside-\(UUID().uuidString)")
        try Data("outside".utf8).write(to: outside)
        defer { try? FileManager.default.removeItem(at: outside) }
        let file = directory.appendingPathComponent("people.json")
        try Data("outside".utf8).write(to: file)
        try BackupIntegrity.writeManifest(in: directory)
        try FileManager.default.removeItem(at: file)
        try FileManager.default.createSymbolicLink(at: file, withDestinationURL: outside)
        XCTAssertThrowsError(try BackupIntegrity.validate(in: directory)) { error in
            XCTAssertEqual(error as? BackupIntegrityError, .unsafeName("people.json"))
        }
    }

    func testRestoreTransactionRollsBackAllStateWhenLaterWriteFails() throws {
        var state = ["people": "old", "forecasts": "old"]
        var rollbackCount = 0

        XCTAssertThrowsError(
            try BackupRestoreTransaction.perform(
                snapshot: { state },
                apply: {
                    state["people"] = "new"
                    throw CocoaError(.fileWriteOutOfSpace)
                },
                rollback: { snapshot in
                    rollbackCount += 1
                    state = snapshot
                }
            )
        )

        XCTAssertEqual(state, ["people": "old", "forecasts": "old"])
        XCTAssertEqual(rollbackCount, 1)
    }

    func testRestoreTransactionDoesNotRollbackAfterSuccessfulCommit() throws {
        var state = ["people": "old"]
        var rollbackCount = 0

        let result = try BackupRestoreTransaction.perform(
            snapshot: { state },
            apply: {
                state["people"] = "new"
                return "committed"
            },
            rollback: { snapshot in
                rollbackCount += 1
                state = snapshot
            }
        )

        XCTAssertEqual(result, "committed")
        XCTAssertEqual(state, ["people": "new"])
        XCTAssertEqual(rollbackCount, 0)
    }

    func testRestoreTransactionReportsRollbackFailure() {
        XCTAssertThrowsError(
            try BackupRestoreTransaction.perform(
                snapshot: { "old" },
                apply: { throw CocoaError(.fileWriteOutOfSpace) },
                rollback: { _ in throw CocoaError(.fileWriteUnknown) }
            )
        ) { error in
            guard case BackupRestoreTransactionError.rollbackFailed = error else {
                return XCTFail("Expected rollbackFailed, got \(error)")
            }
        }
    }

    func testUnlistedFileIsRejectedEvenWhenManifestEntriesAreValid() throws {
        let listed = directory.appendingPathComponent("people.json")
        try Data("people".utf8).write(to: listed)
        try BackupIntegrity.writeManifest(in: directory)
        try Data("unexpected".utf8).write(to: directory.appendingPathComponent("forecasts.json"))

        XCTAssertThrowsError(try BackupIntegrity.validate(in: directory)) { error in
            XCTAssertEqual(error as? BackupIntegrityError, .unexpectedFile("forecasts.json"))
        }
    }

}

/// D02: batch preflight preserves both local and incoming evidence on conflict.
@MainActor
final class PeopleImportSafetyTests: XCTestCase {
    private let a = UUID(uuidString: "AAAAAAAA-0000-4000-8000-000000000001")!
    private let b = UUID(uuidString: "BBBBBBBB-0000-4000-8000-000000000002")!
    private func person(_ id: UUID, birth: Double = 0) -> Person {
        Person(id: id, name: "合成同名", birthEpoch: birth)
    }

    func testSameNameWithDifferentUUIDsRemainsDistinct() throws {
        let merged = try PeopleStore.mergedImport(existing: [person(a)], incoming: [person(b)])
        XCTAssertEqual(merged.map(\.id), [a, b])
    }

    func testCaseEquivalentUUIDAndRepeatedImportAreIdempotent() throws {
        let lower = try XCTUnwrap(UUID(uuidString: a.uuidString.lowercased()))
        let original = [person(a)]
        let once = try PeopleStore.mergedImport(existing: original, incoming: [person(lower), person(lower)])
        XCTAssertEqual(once, original)
        XCTAssertEqual(try PeopleStore.mergedImport(existing: once, incoming: original), original)
    }

    func testConflictAfterValidNewRecordRejectsEntireBatch() {
        let original = [person(a)]
        XCTAssertThrowsError(try PeopleStore.mergedImport(existing: original, incoming: [person(b), person(a, birth: 86400)]))
        XCTAssertEqual(original, [person(a)])
    }

    func testConflictingDuplicatesWithinIncomingBatchAreRejected() {
        XCTAssertThrowsError(try PeopleStore.mergedImport(existing: [], incoming: [person(a), person(a, birth: 86400)]))
    }

    func testConflictingExistingUUIDsAreNotSilentlyRepaired() {
        XCTAssertThrowsError(try PeopleStore.mergedImport(existing: [person(a), person(a, birth: 86400)], incoming: [person(b)]))
    }

    func testMissingOrMalformedUUIDIsNotRegenerated() throws {
        let encoded = try JSONEncoder().encode(person(a))
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        object.removeValue(forKey: "id")
        XCTAssertThrowsError(try JSONDecoder().decode(Person.self, from: JSONSerialization.data(withJSONObject: object)))
        object["id"] = "not-a-uuid"
        XCTAssertThrowsError(try JSONDecoder().decode(Person.self, from: JSONSerialization.data(withJSONObject: object)))
    }

    func testImportWriteFailureRestoresOriginalPeople() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("PeopleImportFailure-" + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        // An existing directory cannot be overwritten by the JSON atomic write.
        // Initialization with injected storage does not read/write currentPersonId.
        let store = PeopleStore(storageURL: directory)
        let original = [person(a)]
        store.people = original
        XCTAssertNil(store.currentPersonId)
        let payload = try JSONEncoder().encode([person(b)])
        XCTAssertThrowsError(try store.importDataChecked(payload))
        XCTAssertEqual(store.people, original)
        XCTAssertNil(store.currentPersonId)
        var isDirectory: ObjCBool = false
        XCTAssertTrue(FileManager.default.fileExists(atPath: directory.path, isDirectory: &isDirectory))
        XCTAssertTrue(isDirectory.boolValue)
    }

    func testRemoveWriteFailurePreservesOriginalPeople() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("PeopleRemoveFailure-" + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = PeopleStore(storageURL: directory)
        let original = [person(a), person(b)]
        store.people = original
        XCTAssertNil(store.currentPersonId)
        store.remove(original[0])
        XCTAssertEqual(store.people, original)
        XCTAssertNil(store.currentPersonId)
        var isDirectory: ObjCBool = false
        XCTAssertTrue(FileManager.default.fileExists(atPath: directory.path, isDirectory: &isDirectory))
        XCTAssertTrue(isDirectory.boolValue)
    }

    func testVersionedAndLegacyExportDecodePreserveUUIDs() throws {
        let array = [person(a), person(b)]
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()
        XCTAssertEqual(try decoder.decode([Person].self, from: encoder.encode(array)), array)
        let wrapped = PeopleExport(schemaVersion: 1, people: array)
        XCTAssertEqual(try decoder.decode(PeopleExport.self, from: encoder.encode(wrapped)).people, array)
    }
}
