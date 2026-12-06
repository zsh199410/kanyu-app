#if canImport(XLNativeGGUF)
import Foundation
import CryptoKit
import XLNativeGGUF

struct XL20NativeError: Error, Equatable {
    let code: Int32
}
struct XL20NativeReceipt: Codable {
    let prompt: String
    let tokens: Int
    let output: String
    let seconds: Double
    let budgetBytes: UInt64
    let availableBeforeBytes: UInt64
    let budgetSource: String
    let processPeakRSSBytes: UInt64
}
private final class XL20Collector {
    var data = Data()
    var stopAfterFirst = false
    var firstToken: (() -> Void)?
    var shouldCancel: (() -> Bool)?
    var receivedFirst = false
    let handle: OpaquePointer
    init(handle: OpaquePointer, stopAfterFirst: Bool) {
        self.handle = handle; self.stopAfterFirst = stopAfterFirst
    }
}
private let xl20Receive: @convention(c) (UnsafePointer<CChar>?, Int, UnsafeMutableRawPointer?) -> Void = { bytes, count, user in
    guard let bytes, let user, count > 0 else { return }
    let sink = Unmanaged<XL20Collector>.fromOpaque(user).takeUnretainedValue()
    sink.data.append(UnsafeRawBufferPointer(start: bytes, count: count).bindMemory(to: UInt8.self))
    if !sink.receivedFirst { sink.receivedFirst = true; sink.firstToken?() }
    if sink.stopAfterFirst || sink.shouldCancel?() == true { xl_cancel(sink.handle) }
}

// Independent validation harness. Synchronous native calls must be on a worker,
// not the UI thread. Native codes are never collapsed to a generic failure.
final class XL20NativeSession {
    private let handle: OpaquePointer
    private let lock = NSLock()
    private(set) var budgetBytes: UInt64 = 0
    private(set) var availableBeforeBytes: UInt64 = 0
    private(set) var budgetSource = "not_loaded"
    init() throws {
        guard let handle = xl_create() else { throw XL20NativeError(code: Int32(XL_LOAD)) }
        self.handle = handle
    }
    deinit { xl_destroy(handle) }
    static func sha256(url: URL) throws -> String {
        let reader = try FileHandle(forReadingFrom: url)
        defer { try? reader.close() }
        var hash = SHA256()
        while let chunk = try reader.read(upToCount: 1_048_576), !chunk.isEmpty {
            try Task.checkCancellation()
            hash.update(data: chunk)
        }
        try Task.checkCancellation()
        return hash.finalize().map { String(format: "%02x", $0) }.joined()
    }
    func load(url: URL, expectedSHA256: String, maximumBudget: UInt64 = 768 * 1024 * 1024) throws {
        try loadVerified(url: url, expectedSHA256: expectedSHA256, maximumBudget: maximumBudget, simulatorFixture: false)
    }
    #if targetEnvironment(simulator)
    // Simulator-only functional evidence. No physical-device budget bypass is compiled.
    func loadSimulatorFixture(url: URL, expectedSHA256: String) throws {
        try loadVerified(url: url, expectedSHA256: expectedSHA256, maximumBudget: 768 * 1024 * 1024, simulatorFixture: true)
    }
    #endif
    private func loadVerified(url: URL, expectedSHA256: String, maximumBudget: UInt64, simulatorFixture: Bool) throws {
        lock.lock(); defer { lock.unlock() }
        let values = try url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey])
        guard values.isRegularFile == true, values.isSymbolicLink != true,
              let size = values.fileSize, size > 4, size <= 512 * 1024 * 1024 else {
            throw XL20NativeError(code: Int32(XL_INVALID))
        }
        guard try Self.sha256(url: url) == expectedSHA256.lowercased() else { throw XL20NativeError(code: Int32(XL_INVALID)) }
        availableBeforeBytes = xl20_available_memory()
        #if targetEnvironment(simulator)
        budgetBytes = simulatorFixture ? min(maximumBudget, 768 * 1024 * 1024) : min(availableBeforeBytes, maximumBudget)
        budgetSource = simulatorFixture ? "simulator_fixture_cap" : "os_proc_available_memory"
        #else
        guard !simulatorFixture else { throw XL20NativeError(code: Int32(XL_INVALID)) }
        budgetBytes = min(availableBeforeBytes, maximumBudget)
        budgetSource = "os_proc_available_memory"
        #endif
        print("XL20_BUDGET available=\(availableBeforeBytes) budget=\(budgetBytes) source=\(budgetSource)")
        try Task.checkCancellation()
        let rc = url.path.withCString { xl_load(handle, $0, budgetBytes) }
        guard rc == XL_OK else { throw XL20NativeError(code: rc) }
    }
    // Test-only low-budget / corrupt trusted fixture path, not exposed in UI.
    func loadRawForTest(url: URL, budget: UInt64) throws {
        lock.lock(); defer { lock.unlock() }
        let rc = url.path.withCString { xl_load(handle, $0, budget) }
        guard rc == XL_OK else { throw XL20NativeError(code: rc) }
    }
    func generate(prompt: String, limit: Int32 = 32, stopAfterFirst: Bool = false, firstToken: (() -> Void)? = nil, shouldCancel: (() -> Bool)? = nil) throws -> XL20NativeReceipt {
        lock.lock(); defer { lock.unlock() }
        guard !prompt.utf8.contains(0) else { throw XL20NativeError(code: Int32(XL_INVALID)) }
        let sink = XL20Collector(handle: handle, stopAfterFirst: stopAfterFirst)
        sink.firstToken = firstToken; sink.shouldCancel = shouldCancel
        if shouldCancel?() == true { throw XL20NativeError(code: Int32(XL_CANCELLED)) }
        var tokens: Int32 = 0
        let start = ProcessInfo.processInfo.systemUptime
        let code = prompt.withCString { p in
            xl_generate(handle, p, limit, xl20Receive, Unmanaged.passUnretained(sink).toOpaque(), &tokens)
        }
        let elapsed = ProcessInfo.processInfo.systemUptime - start
        if shouldCancel?() == true { throw XL20NativeError(code: Int32(XL_CANCELLED)) }
        guard code == XL_OK else { throw XL20NativeError(code: code) }
        guard let text = String(data: sink.data, encoding: .utf8), !text.isEmpty else { throw XL20NativeError(code: Int32(XL_OUTPUT)) }
        return XL20NativeReceipt(prompt: prompt, tokens: Int(tokens), output: text, seconds: elapsed,
                                 budgetBytes: budgetBytes, availableBeforeBytes: availableBeforeBytes, budgetSource: budgetSource,
                                 processPeakRSSBytes: xl20_peak_rss_bytes())
    }
    func cancel() { xl_cancel(handle) }
    func unload() throws {
        lock.lock(); defer { lock.unlock() }
        let code = xl_unload(handle)
        guard code == XL_OK else { throw XL20NativeError(code: code) }
    }
}
#endif
