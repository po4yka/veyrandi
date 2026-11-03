import Foundation
import VeyrandiApplication

/// Anthropic Messages API with structured output. Forced tool use is refused by current large models, so the
/// schema goes in `output_config.format`.
struct AnthropicMessagesAdapter: NativeAIAdapter {
    let provider = NativeAIProvider.anthropic
    static let version = "2023-06-01"
    /// Models that Anthropic lists as Covered Models keep data for 30 days.
    static let retainingFamilies = ["fable", "mythos"]

    private func headers(_ key: String) -> [String: String] {
        ["x-api-key": key, "anthropic-version": Self.version, "Content-Type": "application/json"]
    }

    func generation(_ request: NativeAIStructuredRequest, key: String) throws -> SecureHTTPRequest {
        var body = try content(request)
        body["max_tokens"] = request.maxOutputTokens
        return .init(
            method: .post, url: try Self.url("https://api.anthropic.com/v1/messages"), headers: headers(key),
            body: try Self.body(body))
    }

    /// Counting is free and has its own rate limit. It takes the same system prompt, message, and schema.
    func countRequest(_ request: NativeAIStructuredRequest, key: String) throws -> SecureHTTPRequest? {
        .init(
            method: .post, url: try Self.url("https://api.anthropic.com/v1/messages/count_tokens"),
            headers: headers(key), body: try Self.body(content(request)))
    }

    private func content(_ request: NativeAIStructuredRequest) throws -> [String: Any] {
        [
            "model": request.model, "system": request.instructions,
            "messages": [["role": "user", "content": request.input]],
            "output_config": ["format": ["type": "json_schema", "schema": try Self.schemaObject(request.schema)]],
        ]
    }

    func parseGeneration(_ response: SecureHTTPResponse) throws -> NativeAIStructuredResponse {
        let body = try requireSuccess(response)
        switch body["stop_reason"] as? String {
        case "refusal": throw NativeAIFailure.refused
        case "max_tokens", "model_context_window_exceeded", "pause_turn": throw NativeAIFailure.truncated
        default: break
        }
        let text = (body["content"] as? [[String: Any]] ?? [])
            .filter { $0["type"] as? String == "text" }.compactMap { $0["text"] as? String }.joined()
        let usage = body["usage"] as? [String: Any]
        return .init(
            json: try Self.answer(text), returnedModel: body["model"] as? String,
            usage: .reported(
                inputTokens: usage?["input_tokens"] as? Int, outputTokens: usage?["output_tokens"] as? Int),
            requestID: response.headers["request-id"])
    }

    func catalogRequest(key: String, after cursor: String?) throws -> SecureHTTPRequest {
        var components = URLComponents(string: "https://api.anthropic.com/v1/models")
        let after = cursor.map { [URLQueryItem(name: "after_id", value: $0)] } ?? []
        components?.queryItems = [.init(name: "limit", value: "100")] + after
        guard let url = components?.url else { throw NativeAIFailure.requestRejected }
        return .init(url: url, headers: headers(key))
    }

    func parseCatalog(_ response: SecureHTTPResponse) throws -> (models: [NativeAIModelDescriptor], next: String?) {
        let body = try requireSuccess(response)
        let models = (body["data"] as? [[String: Any]] ?? []).compactMap { item -> NativeAIModelDescriptor? in
            // A model without a reported structured-output capability cannot run a task that needs it.
            guard let id = item["id"] as? String,
                (item["capabilities"] as? [String: Any])?["structured_outputs"] as? Bool == true,
                item["lifecycle"] as? String != "retired"
            else { return nil }
            return .init(
                id: id, displayName: item["display_name"] as? String ?? id,
                contextTokens: item["max_input_tokens"] as? Int,
                requiresRetention: Self.retainingFamilies.contains { id.contains($0) })
        }
        let next = body["has_more"] as? Bool == true ? body["last_id"] as? String : nil
        return (models, next)
    }

    func accountRequest(key: String) throws -> SecureHTTPRequest {
        guard let url = URL(string: "https://api.anthropic.com/v1/models?limit=1") else {
            throw NativeAIFailure.requestRejected
        }
        return .init(url: url, headers: headers(key))
    }

    func parseAccount(_ response: SecureHTTPResponse, key: String) throws -> NativeAIAccountFacts {
        _ = try requireSuccess(response)
        return .init(suffix: Self.suffix(key))
    }

    func failure(status: Int, body: [String: Any]) -> NativeAIFailure {
        let error = body["error"] as? [String: Any]
        let detail = (error?["details"] as? [String: Any])?["error_code"] as? String
        // Anthropic reports a low credit balance as an invalid request.
        let message = (error?["message"] as? String ?? "").lowercased()
        if message.contains("credit balance") { return .creditExhausted }
        switch (error?["type"] as? String, status) {
        case ("authentication_error", _), (_, 401): return .keyRejected
        case ("permission_error", _), (_, 403): return .permissionDenied
        case ("not_found_error", _), (_, 404): return .modelUnavailable
        case ("billing_error", _), (_, 402): return .creditExhausted
        case ("rate_limit_error", _), (_, 429):
            return detail == "enforced_spend_limit_reached" ? .spendLimit : .rateLimited
        case ("overloaded_error", _), (_, 529): return .overloaded
        case ("timeout_error", _), (_, 504): return .timedOut
        case ("invalid_request_error", _), ("request_too_large", _), (_, 400..<500): return .requestRejected
        default: return .serverError
        }
    }
}
