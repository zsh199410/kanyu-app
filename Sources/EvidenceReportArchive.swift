import Foundation

/// Explicitly saved evidence PDFs; independent of legacy name-based reports.
struct EvidenceReportArchive {
    enum Scope { case all, owner(UUID), unassigned }
    enum Failure: Error { case invalidInput, unsafeDirectory, invalidRecord }
    struct Record: Codable, Equatable, Identifiable {
        let id: UUID
        let ownerID: UUID?
        let title: String
        let createdAt: Date
        let byteCount: Int
    }
    struct Item: Identifiable {
        let record: Record
        let pdfURL: URL
        var id: UUID { record.id }
    }
    let root: URL
    private let fm = FileManager.default
    private static let maxBytes = 20_000_000

    private func directoryIsSafe(_ url: URL) throws -> Bool {
        let values = try url.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
        return values.isDirectory == true && values.isSymbolicLink != true
    }
    private func regularFile(_ url: URL) throws -> Int {
        let values = try url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey])
        guard values.isRegularFile == true, values.isSymbolicLink != true, let size = values.fileSize else {
            throw Failure.invalidRecord
        }
        return size
    }
    private func write(_ data: Data, to url: URL) throws {
        #if os(iOS)
        try data.write(to: url, options: [.atomic, .completeFileProtection])
        #else
        try data.write(to: url, options: .atomic)
        #endif
    }
    func save(pdf: Data, title: String, ownerID: UUID?) throws -> Item {
        guard !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              title.utf8.count <= 1024, pdf.count <= Self.maxBytes,
              pdf.starts(with: Data("%PDF-".utf8)) else { throw Failure.invalidInput }
        try fm.createDirectory(at: root, withIntermediateDirectories: true)
        guard try directoryIsSafe(root) else { throw Failure.unsafeDirectory }
        let record = Record(id: UUID(), ownerID: ownerID, title: title, createdAt: Date(), byteCount: pdf.count)
        let stage = root.appendingPathComponent(".stage-" + record.id.uuidString, isDirectory: true)
        let final = root.appendingPathComponent(record.id.uuidString, isDirectory: true)
        try fm.createDirectory(at: stage, withIntermediateDirectories: false)
        defer { try? fm.removeItem(at: stage) }
        try write(pdf, to: stage.appendingPathComponent("report.pdf"))
        try write(JSONEncoder().encode(record), to: stage.appendingPathComponent("record.json"))
        try fm.moveItem(at: stage, to: final)
        return Item(record: record, pdfURL: final.appendingPathComponent("report.pdf"))
    }
    private func read(_ folder: URL) throws -> Item {
        guard let id = UUID(uuidString: folder.lastPathComponent), try directoryIsSafe(folder) else { throw Failure.invalidRecord }
        let manifest = folder.appendingPathComponent("record.json")
        let pdf = folder.appendingPathComponent("report.pdf")
        let manifestSize = try regularFile(manifest)
        guard (1...8192).contains(manifestSize) else { throw Failure.invalidRecord }
        let record = try JSONDecoder().decode(Record.self, from: Data(contentsOf: manifest))
        guard record.id == id, record.createdAt.timeIntervalSince1970.isFinite,
              !record.title.isEmpty, record.title.utf8.count <= 1024,
              (5...Self.maxBytes).contains(record.byteCount),
              try regularFile(pdf) == record.byteCount else { throw Failure.invalidRecord }
        let handle = try FileHandle(forReadingFrom: pdf)
        defer { try? handle.close() }
        guard try handle.read(upToCount: 5) == Data("%PDF-".utf8) else { throw Failure.invalidRecord }
        return Item(record: record, pdfURL: pdf)
    }
    func scan(scope: Scope) throws -> [Item] {
        guard fm.fileExists(atPath: root.path) else { return [] }
        guard try directoryIsSafe(root) else { throw Failure.unsafeDirectory }
        let folders = try fm.contentsOfDirectory(at: root, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])
        return folders.compactMap { try? read($0) }.filter { item in
            switch scope {
            case .all: return true
            case .owner(let id): return item.record.ownerID == id
            case .unassigned: return item.record.ownerID == nil
            }
        }.sorted {
            if $0.record.createdAt != $1.record.createdAt { return $0.record.createdAt > $1.record.createdAt }
            return $0.id.uuidString < $1.id.uuidString
        }
    }
}
