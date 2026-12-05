import Foundation

private final class XLNoRedirect: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest,
                    completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

struct XLLANInference {
    let endpoint: XLEndpoint
    let model: String

    // No implicit remote fallback; consent is supplied for each call.
    func generate(prompt: String, consent: Bool, apiKey: String?,
                  onText: @MainActor (String) -> Void) async throws {
        guard consent else { throw XLServiceError.consentRequired }
        guard !model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              model.utf8.count <= 256, prompt.utf8.count <= 24_000 else { throw XLServiceError.invalidInput }
        struct Body: Encodable {
            let model: String; let messages: [XLMessage]; let stream: Bool; let max_tokens: Int
        }
        var request = URLRequest(url: endpoint.chat)
        request.httpMethod = "POST"
        request.timeoutInterval = 120
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
        if let apiKey, !apiKey.isEmpty {
            guard !apiKey.contains("\r"), !apiKey.contains("\n") else { throw XLServiceError.invalidInput }
            request.setValue("Bearer " + apiKey, forHTTPHeaderField: "Authorization")
        }
        request.httpBody = try JSONEncoder().encode(Body(model: model, messages: [
            XLMessage(role: "system", content: XLPrompt.instruction),
            XLMessage(role: "user", content: prompt)
        ], stream: true, max_tokens: 1536))
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpCookieStorage = nil
        configuration.urlCache = nil
        configuration.timeoutIntervalForResource = 180
        let session = URLSession(configuration: configuration, delegate: XLNoRedirect(), delegateQueue: nil)
        defer { session.invalidateAndCancel() }
        let (bytes, response) = try await session.bytes(for: request)
        guard let http = response as? HTTPURLResponse else { throw XLServiceError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else { throw XLServiceError.server(http.statusCode) }
        guard http.value(forHTTPHeaderField: "Content-Type")?.lowercased().contains("text/event-stream") == true else {
            throw XLServiceError.invalidResponse
        }
        var parser = XLSSEParser(), total = 0
        for try await line in bytes.lines {
            try Task.checkCancellation()
            switch try parser.push(line) {
            case .ignore: continue
            case .end: return
            case .text(let token):
                total += token.utf8.count
                guard total <= 65_536 else { throw XLServiceError.outputLimit }
                await onText(token)
            }
        }
        throw XLServiceError.truncated
    }
}
