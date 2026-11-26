import Foundation
import VeyrandiApplication

struct OpenAIResponsesAdapter: NativeAIAdapter {
    var provider: NativeAIProvider = .openAI
    private enum Reasoning: String {
        case omitted, low, high

        static func supported(by model: String) -> Self? {
            switch model {
            case "gpt-4o", "gpt-4o-2024-08-06", "gpt-4o-2024-11-20", "gpt-4o-mini", "gpt-4o-mini-2024-07-18",
                "gpt-4.1", "gpt-4.1-2025-04-14", "gpt-4.1-mini", "gpt-4.1-mini-2025-04-14":
                .omitted
            case "gpt-5-pro", "gpt-5-pro-2025-10-06":
                .high
            case "gpt-5", "gpt-5-2025-08-07", "gpt-5-mini", "gpt-5-mini-2025-08-07",
                "gpt-5-nano", "gpt-5-nano-2025-08-07", "gpt-5.1", "gpt-5.1-2025-11-13",
                "gpt-5.2", "gpt-5.2-2025-12-11", "gpt-5.4", "gpt-5.4-2026-03-05",
                "gpt-5.4-mini", "gpt-5.4-mini-2026-03-17", "gpt-5.4-nano", "gpt-5.4-nano-2026-03-17",
                "gpt-5.5", "gpt-5.5-2026-04-23", "gpt-5.6-luna", "gpt-5.6-sol", "gpt-5.6-terra",
                "gpt-6-astra", "gpt-6-luna", "gpt-6-sol", "gpt-6.1-sol", "gpt-6.1-terra",
                "gpt-6.2-sol", "gpt-6.2-astra":
                .low
            default: nil
            }
        }
    }

    private func headers(_ key: String) -> [String: String] {
        ["Authorization": "Bearer " + key, "Content-Type": "application/json"]
    }

    func generation(_ request: NativeAIStructuredRequest, key: String) throws -> SecureHTTPRequest {
        var body = try content(request)
        body["store"] = false
        if provider == .chatGPTPlan {
            body["input"] = [["role": "user", "content": request.input]]
            body["stream"] = true
        } else {
            body["max_output_tokens"] = request.maxOutputTokens
        }
        return .init(
            method: .post, url: try Self.url("https://api.openai.com/v1/responses"), headers: headers(key),
            body: try Self.body(body))
    }

    func countRequest(_ request: NativeAIStructuredRequest, key: String) throws -> SecureHTTPRequest? {
        .init(
            method: .post, url: try Self.url("https://api.openai.com/v1/responses/input_tokens"),
            headers: headers(key), body: try Self.body(content(request)))
    }

    private func content(_ request: NativeAIStructuredRequest) throws -> [String: Any] {
        let format: [String: Any] = [
            "type": "json_schema", "name": request.schemaName, "strict": true,
            "schema": try Self.schemaObject(request.schema),
        ]
        var body: [String: Any] = [
            "model": request.model, "instructions": request.instructions, "input": request.input,
            "text": ["format": format],
        ]
        let reasoning = Reasoning.supported(by: request.model)
        if provider == .openAI && reasoning == nil { throw NativeAIFailure.modelUnavailable }
        if let reasoning, reasoning != .omitted { body["reasoning"] = ["effort": reasoning.rawValue] }
        return body
    }

    func parseGeneration(body: [String: Any], headers: [String: String]) throws -> NativeAIStructuredResponse {
        if let error = body["error"] as? [String: Any], !error.isEmpty { throw failure(status: 500, body: body) }
        let content = (body["output"] as? [[String: Any]] ?? [])
            .filter { $0["type"] as? String == "message" }
            .flatMap { $0["content"] as? [[String: Any]] ?? [] }
        if content.contains(where: { $0["type"] as? String == "refusal" }) { throw NativeAIFailure.refused }
        guard body["status"] as? String == "completed" else {
            let reason = (body["incomplete_details"] as? [String: Any])?["reason"] as? String
            throw reason == "content_filter" ? NativeAIFailure.refused : NativeAIFailure.truncated
        }
        let text = content.filter { $0["type"] as? String == "output_text" }.compactMap { $0["text"] as? String }
            .joined()
        let usage = body["usage"] as? [String: Any]
        return .init(
            json: try Self.answer(text), returnedModel: body["model"] as? String,
            usage: .reported(
                inputTokens: usage?["input_tokens"] as? Int, outputTokens: usage?["output_tokens"] as? Int),
            requestID: headers["x-request-id"])
    }

    func catalogRequest(key: String, after cursor: String?) throws -> SecureHTTPRequest {
        .init(url: try Self.url("https://\(provider.apiHost)/v1/models"), headers: headers(key))
    }

    func parseCatalog(_ response: SecureHTTPResponse) throws -> (models: [NativeAIModelDescriptor], next: String?) {
        if provider == .chatGPTPlan {
            let body = try requireSuccess(response)
            guard let entries = body["models"] as? [[String: Any]] else { throw NativeAIFailure.invalidOutput }
            return (
                entries.compactMap { entry in
                    guard entry["visibility"] as? String == "list", let id = entry["slug"] as? String,
                        !id.isEmpty, let name = entry["display_name"] as? String
                    else { return nil }
                    return .init(id: id, displayName: name)
                }, nil
            )
        }
        struct Page: Decodable {
            let object: String
            let data: [Model]
        }
        struct Model: Decodable {
            let id: String
            let shutdownDate: String?
        }
        let page = try decodeModelList(Page.self, from: response)
        guard page.object == "list" else { throw NativeAIFailure.invalidOutput }
        let models = try page.data.compactMap { model -> NativeAIModelDescriptor? in
            guard !model.id.isEmpty else { throw NativeAIFailure.invalidOutput }
            guard model.shutdownDate == nil, Reasoning.supported(by: model.id) != nil else { return nil }
            return .init(id: model.id, displayName: model.id)
        }
        return (models, nil)
    }

    func accountRequest(key: String) throws -> SecureHTTPRequest { try catalogRequest(key: key, after: nil) }

    func parseAccount(_ response: SecureHTTPResponse, key: String) throws -> NativeAIAccountFacts {
        _ = try parseCatalog(response)
        return .init(suffix: Self.suffix(key))
    }

    func failure(status: Int, body: [String: Any]) -> NativeAIFailure {
        let error = body["error"] as? [String: Any]
        let code = [error?["code"], error?["type"]].compactMap { $0 as? String }.joined(separator: " ")
        if provider == .chatGPTPlan, let failure = Self.planErrors[error?["code"] as? String ?? ""] { return failure }
        switch status {
        case 401: return .keyRejected
        case 403: return .permissionDenied
        case 404: return .modelUnavailable
        case 400 where code.contains("model_not_found"): return .modelUnavailable
        case 429: return Self.limit(code)
        case 503: return .overloaded
        case 400..<500: return .requestRejected
        default: return .serverError
        }
    }

    private static let planErrors: [String: NativeAIFailure] = [
        "subscription_sharing_usage_limit_exceeded": .spendLimit,
        "subscription_sharing_usage_unavailable": .overloaded,
        "subscription_sharing_user_unavailable": .overloaded,
        "subscription_sharing_user_not_eligible": .permissionDenied,
        "subscription_sharing_unsupported_capability": .requestRejected,
    ]

    private static func limit(_ code: String) -> NativeAIFailure {
        if code.contains("insufficient_quota") || code.contains("credit_balance") { return .creditExhausted }
        if code.contains("spend_limit") || code.contains("usage_limit") { return .spendLimit }
        return .rateLimited
    }
}
