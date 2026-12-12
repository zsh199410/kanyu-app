import Foundation
import XCTest
@testable import KanyuQwenKit

final class QwenManifestTests: XCTestCase {
    private func metadata() -> [String: Any] {
        let rows: [[String: Any]] = QwenManifest.required.sorted().map { name in
            if name == "model.safetensors" {
                return ["rfilename": name, "size": QwenManifest.weightBytes,
                        "lfs": ["size": QwenManifest.weightBytes, "sha256": QwenManifest.weightHash]]
            }
            return ["rfilename": name, "size": 2, "blobId": String(repeating: "a", count: 40)]
        }
        return ["id": QwenManifest.model, "sha": QwenManifest.revision, "siblings": rows]
    }
    private func parse(_ m: [String: Any]) throws -> QwenManifest {
        try QwenManifest.parse(JSONSerialization.data(withJSONObject: m))
    }
    func testExactMetadata() throws {
        let m = try parse(metadata())
        XCTAssertEqual(Set(m.files.map(\.name)), QwenManifest.required)
        XCTAssertEqual(m.files.count, 10)
        XCTAssertEqual(m.totalBytes, QwenManifest.weightBytes + 18)
        try JSONDecoder().decode(QwenManifest.self, from: JSONEncoder().encode(m)).validate()
    }
    func testRevisionAndRepositoryRejected() throws {
        var m = metadata(); m["sha"] = "main"
        XCTAssertThrowsError(try parse(m))
        m = metadata(); m["id"] = "other"
        XCTAssertThrowsError(try parse(m))
    }
    func testMissingDuplicateUnsafeAndWrongDigestRejected() throws {
        var m = metadata()
        let rows = try XCTUnwrap(m["siblings"] as? [[String: Any]])
        m["siblings"] = Array(rows.dropFirst()); XCTAssertThrowsError(try parse(m))
        m["siblings"] = rows + [rows[0]]; XCTAssertThrowsError(try parse(m))
        m["siblings"] = rows + [["rfilename": "../x", "size": 1, "blobId": String(repeating: "a", count: 40)]]
        XCTAssertThrowsError(try parse(m))
        var bad = rows
        let i = try XCTUnwrap(bad.firstIndex(where: { $0["rfilename"] as? String == "model.safetensors" }))
        bad[i]["lfs"] = ["size": QwenManifest.weightBytes, "sha256": String(repeating: "0", count: 64)]
        m["siblings"] = bad; XCTAssertThrowsError(try parse(m))
    }
}
