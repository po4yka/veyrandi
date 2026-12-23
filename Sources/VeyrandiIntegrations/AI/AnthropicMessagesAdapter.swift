import Foundation
import VeyrandiApplication

struct AnthropicMessagesAdapter: NativeAIAdapter {
    let provider = NativeAIProvider.anthropic
    static let version = "2026-10-21"
    static let retainingModels = ["fable", "mythos", "opus-5-6"]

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

    func parseGeneration(body: [String: Any], headers: [String: String]) throws -> NativeAIStructuredResponse {
        switch body["stop_reason"] as? String {
        case "refusal": throw NativeAIFailure.refused
        case "schema_enforcement_failed": throw NativeAIFailure.invalidOutput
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
            requestID: headers["request-id"])
    }

    func catalogRequest(key: String, after cursor: String?) throws -> SecureHTTPRequest {
        var components = URLComponents(string: "https://api.anthropic.com/v1/models")
        let after = cursor.map { [URLQueryItem(name: "after_id", value: $0)] } ?? []
        components?.queryItems = [.init(name: "limit", value: "100")] + after
        guard let url = components?.url else { throw NativeAIFailure.requestRejected }
        return .init(url: url, headers: headers(key))
    }

    func parseCatalog(_ response: SecureHTTPResponse) throws -> (models: [NativeAIModelDescriptor], next: String?) {
        struct Page: Decodable {
            let data: [Model]
            let hasMore: Bool
            let lastId: String?
        }
        struct Model: Decodable {
            let id: String
            let displayName: String?
            let maxInputTokens: Int?
            let lifecycle: String?
            let capabilities: Capabilities?
        }
        struct Capabilities: Decodable {
            let structuredOutputs: Support?
        }
        struct Support: Decodable {
            let supported: Bool
        }
        let page = try decodeModelList(Page.self, from: response)
        if page.hasMore, page.lastId?.isEmpty != false || page.data.isEmpty { throw NativeAIFailure.invalidOutput }
        let models = try page.data.compactMap { model -> NativeAIModelDescriptor? in
            guard !model.id.isEmpty else { throw NativeAIFailure.invalidOutput }
            guard model.capabilities?.structuredOutputs?.supported == true, model.lifecycle != "retired" else {
                return nil
            }
            return .init(
                id: model.id, displayName: model.displayName ?? model.id, contextTokens: model.maxInputTokens,
                requiresRetention: Self.retainingModels.contains { model.id.contains($0) })
        }
        return (models, page.hasMore ? page.lastId : nil)
    }

    func accountRequest(key: String) throws -> SecureHTTPRequest {
        guard let url = URL(string: "https://\(provider.apiHost)/v1/models?limit=1") else {
            throw NativeAIFailure.requestRejected
        }
        return .init(url: url, headers: headers(key))
    }

    func parseAccount(_ response: SecureHTTPResponse, key: String) throws -> NativeAIAccountFacts {
        _ = try parseCatalog(response)
        return .init(suffix: Self.suffix(key))
    }

    func failure(status: Int, body: [String: Any]) -> NativeAIFailure {
        let error = body["error"] as? [String: Any]
        let detail = (error?["details"] as? [String: Any])?["error_code"] as? String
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
