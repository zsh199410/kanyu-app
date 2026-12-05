import Foundation

private final class XLDownloadNoRedirect: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest,
                    completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

enum XLDownloadError: Error, LocalizedError {
    case busy, invalidSpec, rangeUnsupported, changed, invalidLength, pendingOther, stagingCorrupt
    var errorDescription: String? {
        switch self {
        case .busy: return "已有模型操作正在运行"
        case .invalidSpec: return "请输入可信 HTTPS 文件地址、精确字节数、SHA256 和许可证"
        case .rangeUnsupported: return "服务端必须支持精确 HTTP 206 Range 和强 ETag"
        case .changed: return "文件身份或规格已改变，请核对后清除旧断点"
        case .invalidLength: return "分段响应长度不正确"
        case .pendingOther: return "已有另一模型断点，请先恢复或清除"
        case .stagingCorrupt: return "断点状态损坏，请清除后重新下载"
        }
    }
}

struct XLDownloadSpec: Codable, Equatable {
    let url: URL
    let bytes: Int64
    let sha256: String
    let license: String
    init(address: String, bytes: Int64, digest: String, license: String) throws {
        guard let c = URLComponents(string: address.trimmingCharacters(in: .whitespacesAndNewlines)),
              c.scheme?.lowercased() == "https", let host = c.host, !host.isEmpty,
              c.user == nil, c.password == nil, c.query == nil, c.fragment == nil,
              let url = c.url, bytes > 4, bytes <= XLRangeContract.maximum,
              XLRangeContract.validDigest(digest), !license.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              license.utf8.count <= 1000 else { throw XLDownloadError.invalidSpec }
        self.url = url; self.bytes = bytes; self.sha256 = digest.lowercased(); self.license = license
    }
}

actor XLModelDownload {
    private struct Receipt: Codable { let spec: XLDownloadSpec; let etag: String }
    private let staging: URL
    private var active = false
    init(staging: URL) { self.staging = staging }

    func discard() throws {
        guard !active else { throw XLDownloadError.busy }
        let fm = FileManager.default
        // This directory is dedicated to model staging only.
        if fm.fileExists(atPath: staging.path) { try fm.removeItem(at: staging) }
    }

    // Pause cancels the current request; fully validated prior ranges remain.
    // Download completion means the existing ModelStore has checked full SHA256 and GGUF magic.
    func run(spec: XLDownloadSpec, store: XLModelStore,
             onProgress: @MainActor (Int64, Int64) -> Void) async throws -> XLModelMetadata {
        guard !active else { throw XLDownloadError.busy }
        active = true; defer { active = false }
        let fm = FileManager.default
        try fm.createDirectory(at: staging, withIntermediateDirectories: true)
        let partial = staging.appendingPathComponent("pending.gguf")
        let state = staging.appendingPathComponent("receipt.json")
        let items = try fm.contentsOfDirectory(atPath: staging.path)
        guard items.allSatisfy({ ["pending.gguf", "receipt.json"].contains($0) }) else { throw XLDownloadError.pendingOther }
        var receipt: Receipt?
        var offset: Int64 = 0
        if fm.fileExists(atPath: state.path) {
            receipt = try JSONDecoder().decode(Receipt.self, from: Data(contentsOf: state))
            guard receipt?.spec == spec, XLRangeContract.strongETag(receipt?.etag) != nil else { throw XLDownloadError.changed }
            let values = try partial.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey])
            guard values.isRegularFile == true, values.isSymbolicLink != true,
                  let n = values.fileSize, n >= 0, Int64(n) <= spec.bytes else { throw XLDownloadError.stagingCorrupt }
            offset = Int64(n)
        } else {
            guard !fm.fileExists(atPath: partial.path) else { throw XLDownloadError.stagingCorrupt }
            guard fm.createFile(atPath: partial.path, contents: nil,
                                attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication]) else {
                throw XLDownloadError.stagingCorrupt
            }
        }
        // Staging and final store coexist during import. Reserve space for both.
        let free = try staging.resourceValues(forKeys: [.volumeAvailableCapacityKey]).volumeAvailableCapacity ?? 0
        guard Int64(free) >= (spec.bytes - offset) + spec.bytes + 64_000_000 else {
            if receipt == nil { try? fm.removeItem(at: partial) }
            throw XLServiceError.diskBudget
        }
        defer {
            // A failure before receiving the first valid identity leaves no resumable state.
            if receipt == nil { try? fm.removeItem(at: partial) }
        }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpCookieStorage = nil
        configuration.urlCache = nil
        configuration.timeoutIntervalForResource = 120
        let session = URLSession(configuration: configuration, delegate: XLDownloadNoRedirect(), delegateQueue: nil)
        defer { session.invalidateAndCancel() }
        await onProgress(offset, spec.bytes)
        while offset < spec.bytes {
            try Task.checkCancellation()
            guard let end = XLRangeContract.requestEnd(offset: offset, total: spec.bytes) else {
                throw XLDownloadError.invalidLength
            }
            var request = URLRequest(url: spec.url)
            request.timeoutInterval = 60
            request.setValue("bytes=\(offset)-\(end)", forHTTPHeaderField: "Range")
            request.setValue("identity", forHTTPHeaderField: "Accept-Encoding")
            if let receipt { request.setValue(receipt.etag, forHTTPHeaderField: "If-Range") }
            let (bytes, response) = try await session.bytes(for: request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 206,
                  XLRangeContract.matches(http.value(forHTTPHeaderField: "Content-Range"), start: offset, end: end, total: spec.bytes),
                  let etag = XLRangeContract.strongETag(http.value(forHTTPHeaderField: "ETag")),
                  (http.value(forHTTPHeaderField: "Content-Encoding") ?? "identity").lowercased() == "identity" else {
                throw XLDownloadError.rangeUnsupported
            }
            if let receipt, receipt.etag != etag { throw XLDownloadError.changed }
            let expected = Int(end - offset + 1)
            var data = Data(); data.reserveCapacity(expected)
            for try await byte in bytes {
                try Task.checkCancellation()
                guard data.count < expected else { throw XLDownloadError.invalidLength }
                data.append(byte)
            }
            guard data.count == expected else { throw XLDownloadError.invalidLength }
            if receipt == nil {
                let first = Receipt(spec: spec, etag: etag)
                try JSONEncoder().encode(first).write(to: state, options: [.atomic, .completeFileProtection])
                receipt = first
            }
            let writer = try FileHandle(forWritingTo: partial)
            do {
                try writer.seek(toOffset: UInt64(offset))
                try writer.write(contentsOf: data)
                try writer.synchronize()
                try writer.close()
            } catch {
                try? writer.truncate(atOffset: UInt64(offset)); try? writer.close()
                throw error
            }
            offset = end + 1
            await onProgress(offset, spec.bytes)
        }
        try Task.checkCancellation()
        do {
            let result = try await store.importGGUF(source: partial, expectedSHA256: spec.sha256, license: spec.license)
            try? fm.removeItem(at: state); try? fm.removeItem(at: partial)
            return result
        } catch XLServiceError.integrity {
            try? fm.removeItem(at: state); try? fm.removeItem(at: partial)
            throw XLServiceError.integrity
        } catch XLServiceError.invalidModel {
            try? fm.removeItem(at: state); try? fm.removeItem(at: partial)
            throw XLServiceError.invalidModel
        }
    }
}
