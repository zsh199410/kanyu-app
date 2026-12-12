import Foundation

// Explicit manual ZIP only. Never used by the iCloud writer.
struct LocalAIBackup {
    let defaults: UserDefaults
    static let filename = "local-ai-history-v2.json"
    static let prefix = "kanyu.ask.history.v2."
    static let maxBytes = 16 * 1024 * 1024
    struct Archive: Codable {
        let schemaVersion: Int
        let records: [LocalAIHistoryRecord]
    }
    enum Failure: LocalizedError {
        case malformed, ownerMissing, conflict, capacity
        var errorDescription: String? {
            switch self {
            case .malformed: return "问答备份格式无效，原记录未修改"
            case .ownerMissing: return "问答备份包含未知人物，先核对对应档案"
            case .conflict: return "问答记录 ID 冲突，原记录未修改"
            case .capacity: return "合并超过历史容量，请先独立保留原备份"
            }
        }
    }
    func snapshot() -> [String: Any] {
        defaults.dictionaryRepresentation().filter { $0.key.hasPrefix(Self.prefix) }
    }
    func rollback(_ values: [String: Any]) {
        for key in snapshot().keys { defaults.removeObject(forKey: key) }
        for (key, value) in values { defaults.set(value, forKey: key) }
    }
    private func validate(_ records: [LocalAIHistoryRecord], owners: Set<UUID>) throws {
        guard records.count <= 20_000 else { throw Failure.capacity }
        var ids = Set<UUID>()
        var counts: [UUID: Int] = [:]
        for r in records {
            guard owners.contains(r.ownerID) else { throw Failure.ownerMissing }
            guard ids.insert(r.id).inserted else { throw Failure.conflict }
            counts[r.ownerID, default: 0] += 1
            guard counts[r.ownerID, default: 0] <= 20 else { throw Failure.capacity }
            guard r.capturedAt.timeIntervalSince1970.isFinite,
                  (2...200).contains(r.question.count), r.rule.utf8.count <= 4096,
                  r.source.utf8.count <= 512, r.facts.count <= 64,
                  Set(r.facts.map(\.id)).count == r.facts.count,
                  r.facts.allSatisfy({ !$0.id.isEmpty && $0.id.utf8.count <= 128 && $0.title.utf8.count <= 512 && $0.value.utf8.count <= 16384 })
            else { throw Failure.malformed }
        }
    }
    func export(owners: Set<UUID>) throws -> Data? {
        let history = LocalAIHistory(defaults: defaults)
        var all: [LocalAIHistoryRecord] = []
        for key in snapshot().keys.sorted() {
            guard let id = UUID(uuidString: String(key.dropFirst(Self.prefix.count))), key == LocalAIHistory.key(id) else { throw Failure.malformed }
            guard owners.contains(id) else { throw Failure.ownerMissing }
            all += try history.read(id)
        }
        guard !all.isEmpty else { return nil }
        try validate(all, owners: owners)
        let data = try JSONEncoder().encode(Archive(schemaVersion: 2, records: all))
        guard data.count <= Self.maxBytes else { throw Failure.capacity }
        return data
    }
    // Preflight all owner scopes and all UUID conflicts before writing any key.
    func merge(_ data: Data, owners: Set<UUID>) throws {
        guard data.count <= Self.maxBytes else { throw Failure.capacity }
        let archive = try JSONDecoder().decode(Archive.self, from: data)
        guard archive.schemaVersion == 2 else { throw Failure.malformed }
        try validate(archive.records, owners: owners)
        var all = try export(owners: owners).map { try JSONDecoder().decode(Archive.self, from: $0).records } ?? []
        var byID = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
        for record in archive.records {
            if let previous = byID[record.id] {
                guard previous == record else { throw Failure.conflict }
            } else {
                byID[record.id] = record
                all.append(record)
            }
        }
        try validate(all, owners: owners)
        let encoded = try Dictionary(grouping: all, by: \.ownerID).mapValues { records in
            try JSONEncoder().encode(records.sorted {
                $0.capturedAt == $1.capturedAt ? $0.id.uuidString < $1.id.uuidString : $0.capturedAt > $1.capturedAt
            })
        }
        for (id, value) in encoded { defaults.set(value, forKey: LocalAIHistory.key(id)) }
    }
}
