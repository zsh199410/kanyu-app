import XCTest
@testable import XLNativeHarness

final class NativeInferenceTests: XCTestCase {
    private let digest = "2e8040ceae7815abe0dcb3540b9995eaa1fa0d2ca9e797d0a635ae4433c68c2d"
    private let prompt = "<|im_start|>user\nWrite a short sentence about the moon.<|im_end|>\n<|im_start|>assistant\n"
    func testPinnedModelAndLifecycle() throws {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "smollm", withExtension: "gguf"))
        XCTAssertEqual(try XL20NativeSession.sha256(url: url), digest)
        let session = try XL20NativeSession()
        XCTAssertThrowsError(try session.loadRawForTest(url: url, budget: 1)) { XCTAssertEqual(($0 as? XL20NativeError)?.code, 2) }
        #if targetEnvironment(simulator)
        // First exercise the real OS budget; the previous run refused with code 2.
        do { try session.load(url: url, expectedSHA256: digest) }
        catch let error as XL20NativeError {
            XCTAssertEqual(error.code, 2)
            guard error.code == 2 else { throw error }
            print("XL20_SIMULATOR_OS_BUDGET_REFUSED code=2")
            try session.loadSimulatorFixture(url: url, expectedSHA256: digest)
        }
        #else
        try session.load(url: url, expectedSHA256: digest)
        #endif
        let result = try session.generate(prompt: prompt)
        XCTAssertGreaterThan(result.tokens, 0)
        XCTAssertFalse(result.output.isEmpty)
        XCTAssertGreaterThan(result.seconds, 0)
        XCTAssertGreaterThan(result.processPeakRSSBytes, 0)
        let data = try JSONEncoder().encode(result)
        let json = try XCTUnwrap(String(data: data, encoding: .utf8))
        print("XL20_REAL_INFERENCE_RECEIPT \(json)")
        let attachment = XCTAttachment(data: data, uniformTypeIdentifier: "public.json")
        attachment.name = "XL20-native-inference.json"; attachment.lifetime = .keepAlways
        add(attachment)
        XCTAssertThrowsError(try session.generate(prompt: prompt, stopAfterFirst: true)) { XCTAssertEqual(($0 as? XL20NativeError)?.code, 5) }
        try session.unload()
        XCTAssertThrowsError(try session.generate(prompt: prompt)) { XCTAssertEqual(($0 as? XL20NativeError)?.code, 3) }
        let bad = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".gguf")
        defer { try? FileManager.default.removeItem(at: bad) }
        try Data("not a model".utf8).write(to: bad)
        XCTAssertThrowsError(try session.loadRawForTest(url: bad, budget: 768 * 1024 * 1024)) { XCTAssertEqual(($0 as? XL20NativeError)?.code, 3) }
        #if targetEnvironment(simulator)
        if result.budgetSource == "simulator_fixture_cap" {
            try session.loadSimulatorFixture(url: url, expectedSHA256: digest)
        } else {
            try session.load(url: url, expectedSHA256: digest)
        }
        #else
        try session.load(url: url, expectedSHA256: digest)
        #endif
        XCTAssertGreaterThan(try session.generate(prompt: prompt, limit: 16).tokens, 0)
        try session.unload()
    }
}
