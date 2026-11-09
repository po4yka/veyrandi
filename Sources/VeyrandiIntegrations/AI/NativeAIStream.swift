import Foundation
import VeyrandiApplication

/// Reads server-sent events from body chunks. An event ends at a blank line; its `data:` lines join into one JSON
/// object. Comments, other fields and the `[DONE]` marker carry no answer and are skipped.
struct NativeAIEventStream {
    private var buffer = Data()

    mutating func append(_ chunk: Data) -> [[String: Any]] {
        buffer.append(contentsOf: chunk.filter { $0 != 0x0D })
        var events: [[String: Any]] = []
        while let end = buffer.firstRange(of: Data([0x0A, 0x0A])) {
            events += Self.event(buffer[buffer.startIndex..<end.lowerBound])
            buffer.removeSubrange(buffer.startIndex..<end.upperBound)
        }
        return events
    }

    /// The last event, when the body ends without a blank line.
    mutating func finish() -> [[String: Any]] {
        defer { buffer = Data() }
        return Self.event(buffer)
    }

    private static func event(_ block: Data) -> [[String: Any]] {
        guard let text = String(data: block, encoding: .utf8) else { return [] }
        let data = text.split(separator: "\n", omittingEmptySubsequences: false)
            .filter { $0.hasPrefix("data:") }
            .map { line in
                let value = line.dropFirst(5)
                return value.hasPrefix(" ") ? value.dropFirst() : value
            }
            .joined(separator: "\n")
        guard !data.isEmpty, data != "[DONE]",
            let object = try? JSONSerialization.jsonObject(with: Data(data.utf8)) as? [String: Any]
        else { return [] }
        return [object]
    }
}

extension NativeAIAdapter {
    /// The generation request with streaming on. Everything else in the body stays the same.
    func streamGeneration(_ request: NativeAIStructuredRequest, key: String) throws -> SecureHTTPRequest {
        let whole = try generation(request, key: key)
        var body = Self.object(whole.body ?? Data())
        body["stream"] = true
        return .init(method: whole.method, url: whole.url, headers: whole.headers, body: try Self.body(body))
    }
}

extension OpenAIResponsesAdapter {
    func streamDelta(_ event: [String: Any]) -> String? {
        event["type"] as? String == "response.output_text.delta" ? event["delta"] as? String : nil
    }

    /// The final event holds the whole response; a stream without one did not complete.
    func streamResponse(_ events: [[String: Any]], text: String) throws -> [String: Any] {
        let final = ["response.completed", "response.incomplete", "response.failed"]
        if let last = events.last(where: { final.contains($0["type"] as? String ?? "") }),
            let response = last["response"] as? [String: Any]
        {
            return response
        }
        if let error = events.last(where: { $0["type"] as? String == "error" }) {
            throw failure(status: 500, body: ["error": error])
        }
        throw NativeAIFailure.truncated
    }
}

extension AnthropicMessagesAdapter {
    func streamDelta(_ event: [String: Any]) -> String? {
        guard event["type"] as? String == "content_block_delta", let delta = event["delta"] as? [String: Any],
            delta["type"] as? String == "text_delta"
        else { return nil }
        return delta["text"] as? String
    }

    /// The message of the start event, with the stop reason and the output use of the delta event.
    func streamResponse(_ events: [[String: Any]], text: String) throws -> [String: Any] {
        if let error = events.last(where: { $0["type"] as? String == "error" }) {
            throw failure(status: 500, body: error)
        }
        guard let end = events.last(where: { $0["type"] as? String == "message_delta" }),
            let stop = (end["delta"] as? [String: Any])?["stop_reason"] as? String
        else { throw NativeAIFailure.truncated }
        let start = events.first { $0["type"] as? String == "message_start" }?["message"] as? [String: Any] ?? [:]
        var usage = start["usage"] as? [String: Any] ?? [:]
        for (key, value) in end["usage"] as? [String: Any] ?? [:] { usage[key] = value }
        var message = start
        message["stop_reason"] = stop
        message["content"] = [["type": "text", "text": text]]
        message["usage"] = usage
        return message
    }
}

extension OpenRouterChatAdapter {
    func streamDelta(_ event: [String: Any]) -> String? {
        let choice = (event["choices"] as? [[String: Any]])?.first
        return (choice?["delta"] as? [String: Any])?["content"] as? String
    }

    /// One completion from the chunks: the text, the last finish reason, and the usage of the last chunk.
    func streamResponse(_ events: [[String: Any]], text: String) throws -> [String: Any] {
        if let error = events.last(where: { $0["error"] != nil }) { return ["error": error["error"] ?? [:]] }
        let finish = events.compactMap { ($0["choices"] as? [[String: Any]])?.first?["finish_reason"] as? String }
            .last
        guard let finish else { throw NativeAIFailure.truncated }
        var body: [String: Any] = [
            "choices": [["message": ["content": text], "finish_reason": finish]]
        ]
        for key in ["id", "model", "provider", "usage"] {
            if let value = events.last(where: { $0[key] != nil })?[key] { body[key] = value }
        }
        return body
    }
}
