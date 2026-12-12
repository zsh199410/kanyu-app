import Foundation

/// Serializes automatic requests across pages. No persisted facts, no model downloads.
@MainActor
final class AutomaticLocalAIQueue {
    static let shared = AutomaticLocalAIQueue()
    private var occupied = false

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
