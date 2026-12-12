import Foundation
@main struct ProfessionalFloorArchiveSmoke {
    static func main() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let archive = ProfessionalFloorArchive(root: root)
        let a = UUID(), b = UUID(), c = UUID()
        let parsed = ProfessionalFloorArchive.identity(a.uuidString + "/" + b.uuidString)
        precondition(parsed?.0 == a && parsed?.1 == b)
        precondition(ProfessionalFloorArchive.identity("../bad") == nil)
        func record(_ marks: [String:String] = ["坎":"卧室"], rotation: Double = 15) -> ProfessionalFloorArchive.Record {
            .init(caseID: a, measurementID: b, sit: "子", period: 9, year: 2026, receipt: "fixture", rotation: rotation, offsetX: 3, offsetY: 5, viewportWidth: 320, marks: marks, image: Data([0xff,0xd8,0xff,0xd9]))
        }
        func load(_ caseID: UUID = a, _ measurement: UUID = b, period: Int = 9, width: Double = 320) throws -> ProfessionalFloorArchive.Record? {
            try archive.load(caseID: caseID, measurementID: measurement, sit: "子", period: period, year: 2026, receipt: "fixture", viewportWidth: width)
        }
        let empty = try load(); precondition(empty == nil)
        try archive.save(record())
        let restored = try load(); precondition(restored == record())
        let other = try load(c); precondition(other == nil)
        let otherMeasurement = try load(a,c); precondition(otherMeasurement == nil)
        do { _ = try load(period: 8); fatalError("wrong period") } catch ProfessionalFloorArchive.Failure.invalidContext {}
        do { _ = try load(width: 400); fatalError("wrong viewport") } catch ProfessionalFloorArchive.Failure.invalidContext {}
        do { try archive.save(record(["未知":"卧室"])); fatalError("invalid palace") } catch ProfessionalFloorArchive.Failure.invalidRecord {}
        do { try archive.save(record(rotation: .nan)); fatalError("invalid rotation") } catch ProfessionalFloorArchive.Failure.invalidRecord {}
        try archive.save(record(["离":"客厅"]))
        let replaced = try load(); precondition(replaced?.marks == ["离":"客厅"])
        try archive.remove(caseID: a, measurementID: b)
        let removed = try load(); precondition(removed == nil)
        print("PASS 12 archive assertions (synthetic JPEG boundary fixture, not actual image decode)")
    }
}
