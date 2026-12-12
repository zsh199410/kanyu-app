import Foundation

/// Explicit private save of a single annotated drawing per case/measurement.
struct ProfessionalFloorArchive {
    enum Failure: Error { case invalidContext, invalidRecord, tooLarge }
    struct Record: Codable, Equatable {
        let caseID: UUID
        let measurementID: UUID
        let sit: String
        let period: Int
        let year: Int
        let receipt: String
        let rotation: Double
        let offsetX: Double
        let offsetY: Double
        let viewportWidth: Double
        let marks: [String: String]
        let image: Data
    }
    let root: URL
    private static let palaces = Set(["巽", "离", "坤", "震", "中", "兑", "艮", "坎", "乾"])
    private static let maxImage = 8_000_000
    private static let maxRecord = 12_000_000

    static func identity(_ raw: String?) -> (UUID, UUID)? {
        guard let raw else { return nil }
        let parts = raw.split(separator: "/", omittingEmptySubsequences: false)
        guard parts.count == 2, let a = UUID(uuidString: String(parts[0])),
              let b = UUID(uuidString: String(parts[1])) else { return nil }
        return (a,b)
    }
    private func url(caseID: UUID, measurementID: UUID) -> URL {
        root.appendingPathComponent(caseID.uuidString + "-" + measurementID.uuidString + ".json")
    }
    private func validate(_ r: Record) throws {
        guard !r.sit.isEmpty, (1...9).contains(r.period), (2000...2050).contains(r.year),
              !r.receipt.isEmpty, r.receipt.utf8.count <= 4096,
              r.rotation.isFinite, (-180...180).contains(r.rotation),
              r.offsetX.isFinite, abs(r.offsetX) <= 1000,
              r.offsetY.isFinite, abs(r.offsetY) <= 1000,
              r.viewportWidth.isFinite, (100...2000).contains(r.viewportWidth),
              r.marks.count <= 9, Set(r.marks.keys).isSubset(of: Self.palaces),
              r.marks.values.allSatisfy({ !$0.isEmpty && $0.count <= 40 }),
              r.image.count <= Self.maxImage, r.image.count >= 4,
              r.image.starts(with: [0xff, 0xd8]), r.image.suffix(2) == Data([0xff, 0xd9]) else { throw Failure.invalidRecord }
    }
    func save(_ r: Record) throws {
        try validate(r)
        let bytes = try JSONEncoder().encode(r)
        guard bytes.count <= Self.maxRecord else { throw Failure.tooLarge }
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        #if os(iOS)
        try bytes.write(to: url(caseID: r.caseID, measurementID: r.measurementID), options: [.atomic, .completeFileProtection])
        #else
        try bytes.write(to: url(caseID: r.caseID, measurementID: r.measurementID), options: .atomic)
        #endif
    }
    func load(caseID: UUID, measurementID: UUID, sit: String, period: Int, year: Int, receipt: String, viewportWidth: Double) throws -> Record? {
        let file = url(caseID: caseID, measurementID: measurementID)
        guard FileManager.default.fileExists(atPath: file.path) else { return nil }
        let resource = try file.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey])
        guard resource.isRegularFile == true, resource.isSymbolicLink != true,
              let count = resource.fileSize, (1...Self.maxRecord).contains(count) else { throw Failure.invalidRecord }
        let r = try JSONDecoder().decode(Record.self, from: Data(contentsOf: file))
        try validate(r)
        guard r.caseID == caseID, r.measurementID == measurementID, r.sit == sit,
              r.period == period, r.year == year, r.receipt == receipt,
              abs(r.viewportWidth - viewportWidth) < 1 else { throw Failure.invalidContext }
        return r
    }
    func remove(caseID: UUID, measurementID: UUID) throws {
        let file = url(caseID: caseID, measurementID: measurementID)
        if FileManager.default.fileExists(atPath: file.path) { try FileManager.default.removeItem(at: file) }
    }
}
