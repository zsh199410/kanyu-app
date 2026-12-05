import Foundation
import CryptoKit

struct XLModelMetadata: Codable, Identifiable {
    let id: UUID
    let name: String
    let sha256: String
    let bytes: Int64
    let license: String
}
actor XLModelStore {
    private let directory: URL
    private let budget: Int64
    init(directory: URL, budget: Int64 = 4_000_000_000) {
        self.directory = directory; self.budget = budget
    }
    // Archive and verify only; deliberately does not claim that GGUF can be executed.
    func importGGUF(source: URL, expectedSHA256: String, license: String) throws -> XLModelMetadata {
        guard source.pathExtension.lowercased() == "gguf", expectedSHA256.count == 64,
              expectedSHA256.allSatisfy({ $0.isASCII && $0.isHexDigit }),
              !license.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw XLServiceError.invalidModel }
        let access = source.startAccessingSecurityScopedResource()
        defer { if access { source.stopAccessingSecurityScopedResource() } }
        let fm = FileManager.default
        try fm.createDirectory(at: directory, withIntermediateDirectories: true)
        let sourceValues = try source.resourceValues(forKeys: [.fileSizeKey,.isRegularFileKey,.isSymbolicLinkKey])
        guard sourceValues.isRegularFile == true, sourceValues.isSymbolicLink != true,
              let fileSize = sourceValues.fileSize, fileSize > 4 else { throw XLServiceError.invalidModel }
        let size = Int64(fileSize)
        var used: Int64 = 0
        for f in try fm.contentsOfDirectory(at: directory, includingPropertiesForKeys: [.fileSizeKey]) {
            let n = Int64(try f.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0)
            guard n >= 0, used <= budget, n <= budget - used else { throw XLServiceError.diskBudget }
            used += n
        }
        let free = try directory.resourceValues(forKeys: [.volumeAvailableCapacityKey]).volumeAvailableCapacity ?? 0
        guard budget > 0, used <= budget, size <= budget - used, Int64(free) >= size + 64_000_000 else {
            throw XLServiceError.diskBudget
        }
        let id = UUID(), temp = directory.appendingPathComponent(id.uuidString + ".partial")
        let final = directory.appendingPathComponent(id.uuidString + ".gguf")
        let metadata = directory.appendingPathComponent(id.uuidString + ".json")
        defer { try? fm.removeItem(at: temp) }
        guard fm.createFile(atPath: temp.path, contents: nil) else { throw XLServiceError.invalidModel }
        let reader = try FileHandle(forReadingFrom: source)
        defer { try? reader.close() }
        let writer = try FileHandle(forWritingTo: temp)
        defer { try? writer.close() }
        guard let magic = try reader.read(upToCount: 4), magic == Data("GGUF".utf8) else { throw XLServiceError.invalidModel }
        var sha = SHA256(), copied: Int64 = 4
        sha.update(data: magic); try writer.write(contentsOf: magic)
        while let chunk = try reader.read(upToCount: 1_048_576), !chunk.isEmpty {
            try Task.checkCancellation()
            copied += Int64(chunk.count)
            guard copied <= size else { throw XLServiceError.integrity }
            sha.update(data: chunk); try writer.write(contentsOf: chunk)
        }
        try writer.synchronize()
        let actual = sha.finalize().map { String(format: "%02x", $0) }.joined()
        guard copied == size, actual == expectedSHA256.lowercased() else { throw XLServiceError.integrity }
        try writer.close()
        try fm.moveItem(at: temp, to: final)
        let info = XLModelMetadata(id: id, name: source.lastPathComponent, sha256: actual, bytes: size, license: license)
        do { try JSONEncoder().encode(info).write(to: metadata, options: [.atomic, .completeFileProtection]) }
        catch { try? fm.removeItem(at: final); throw error }
        return info
    }
    func list() throws -> [XLModelMetadata] {
        let fm = FileManager.default
        guard fm.fileExists(atPath: directory.path) else { return [] }
        return try fm.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "json" }
            .map { try JSONDecoder().decode(XLModelMetadata.self, from: Data(contentsOf: $0)) }
    }
    func remove(id: UUID) throws {
        let fm = FileManager.default
        for ext in ["gguf", "json"] {
            let url = directory.appendingPathComponent(id.uuidString).appendingPathExtension(ext)
            if fm.fileExists(atPath: url.path) { try fm.removeItem(at: url) }
        }
    }
}
