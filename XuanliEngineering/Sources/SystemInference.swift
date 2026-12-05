import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

enum XLSystemInference {
    static var available: Bool {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) { return SystemLanguageModel.default.isAvailable }
        #endif
        return false
    }

    static func generate(prompt: String, onSnapshot: @MainActor (String) -> Void) async throws {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            guard SystemLanguageModel.default.isAvailable else { throw XLServiceError.unavailable }
            let session = LanguageModelSession(instructions: XLPrompt.instruction)
            let stream = session.streamResponse(to: prompt)
            for try await partial in stream {
                try Task.checkCancellation()
                guard partial.content.utf8.count <= 65_536 else { throw XLServiceError.outputLimit }
                await onSnapshot(partial.content)
            }
            return
        }
        #endif
        throw XLServiceError.unavailable
    }
}
