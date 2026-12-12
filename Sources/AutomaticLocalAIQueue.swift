import Foundation
import CryptoKit

/// Serializes automatic requests across pages. No persisted facts, no model downloads.
@MainActor
final class AutomaticLocalAIQueue {
    static let shared = AutomaticLocalAIQueue()
    private var occupied = false

    private struct CacheInput: Encodable {
        let provider: String
        let question: String
        let facts: [LocalAIFact]
    }
    private struct CacheEntry {
        let raw: String
        let inserted: TimeInterval
    }
    private var cache: [String: CacheEntry] = [:]
    private var cacheEpoch = UUID()

    func clearCache() {
        cache.removeAll()
        cacheEpoch = UUID()
    }
    private let cacheLifetime: TimeInterval = 120
    private let cacheLimit = 16

    // Only a digest and a validated ID array live in memory. No chart text or disk cache.
    func select(provider: any LocalAIProvider, question: String, facts: [LocalAIFact]) async throws -> String {
        try Task.checkCancellation()
        let epoch = cacheEpoch
        let now = ProcessInfo.processInfo.systemUptime
        cache = cache.filter { now - $0.value.inserted < cacheLifetime }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let bytes = try encoder.encode(CacheInput(provider: provider.displayName, question: question, facts: facts))
        let key = SHA256.hash(data: bytes).map { String(format: "%02x", $0) }.joined()
        if provider.isAvailable, let hit = cache[key],
           LocalAISelection.validate(hit.raw, facts: facts) != nil { return hit.raw }
        let raw = try await provider.select(question: question, facts: facts)
        try Task.checkCancellation()
        if epoch == cacheEpoch, LocalAISelection.validate(raw, facts: facts) != nil {
            if cache.count >= cacheLimit, let oldest = cache.min(by: { $0.value.inserted < $1.value.inserted }) {
                cache.removeValue(forKey: oldest.key)
            }
            cache[key] = CacheEntry(raw: raw, inserted: ProcessInfo.processInfo.systemUptime)
        }
        return raw
    }

    func acquire() async throws {
        while occupied {
            try Task.checkCancellation()
            try await Task.sleep(nanoseconds: 150_000_000)
        }
        try Task.checkCancellation()
        occupied = true
    }

    func release() { occupied = false }

    // Keep complete fact values, never truncate original source text.
    static func bounded(question: String, facts: [LocalAIFact]) -> [LocalAIFact] {
        var result: [LocalAIFact] = []
        for fact in facts.prefix(32) {
            let trial = result + [fact]
            guard let prompt = try? LocalAISelection.prompt(question: question, facts: trial),
                  prompt.utf8.count <= 8000 else { continue }
            result = trial
        }
        return result
    }
}
