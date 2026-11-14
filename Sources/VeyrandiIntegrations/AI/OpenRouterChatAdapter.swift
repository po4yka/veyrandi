import VeyrandiApplication

/// OpenRouter Chat Completions. OpenRouter receives the request and forwards it to an upstream endpoint. The
/// routing policy is fixed: no data collection, zero-retention endpoints only, every parameter supported, and no
/// fallback to another endpoint, so an unavailable endpoint fails closed.
struct OpenRouterChatAdapter: NativeAIAdapter {
    let provider = NativeAIProvider.openRouter
    /// The reviewed model of a generation, checked against the model that answers.
    var requested: String?
    static var routing: [String: Any] {
        [
            "data_collection": "deny", "zdr": true, "require_parameters": true, "allow_fallbacks": false,
        ]
    }

    private func headers(_ key: String) -> [String: String] {
        ["Authorization": "Bearer " + key, "Content-Type": "application/json", "X-OpenRouter-Title": "Veyrandi"]
    }

    func generation(_ request: NativeAIStructuredRequest, key: String) throws -> SecureHTTPRequest {
        let body: [String: Any] = [
            "model": request.model, "max_completion_tokens": request.maxOutputTokens,
            "messages": [
                ["role": "system", "content": request.instructions], ["role": "user", "content": request.input],
            ],
            "response_format": [
                "type": "json_schema",
                "json_schema": [
                    "name": request.schemaName, "strict": true, "schema": try Self.schemaObject(request.schema),
                ],
            ],
            "provider": Self.routing,
        ]
        return .init(
            method: .post, url: try Self.url("https://openrouter.ai/api/v1/chat/completions"), headers: headers(key),
            body: try Self.body(body))
    }

    func parseGeneration(body: [String: Any], headers: [String: String]) throws -> NativeAIStructuredResponse {
        // A success status can still carry only an error.
        if let error = body["error"] as? [String: Any] {
            throw failure(status: error["code"] as? Int ?? 500, body: body)
        }
        guard let choice = (body["choices"] as? [[String: Any]])?.first else { throw NativeAIFailure.invalidOutput }
        let message = choice["message"] as? [String: Any]
        if let refusal = message?["refusal"] as? String, !refusal.isEmpty { throw NativeAIFailure.refused }
        switch choice["finish_reason"] as? String {
        case "length": throw NativeAIFailure.truncated
        case "content_filter": throw NativeAIFailure.refused
        case "error": throw NativeAIFailure.serverError
        default: break
        }
        let usage = body["usage"] as? [String: Any]
        let returned = body["model"] as? String
        // The reviewed model must answer. A dated variant of the same slug is the same model.
        if let returned, let requested, !Self.isSameModel(returned, requested: requested) {
            throw NativeAIFailure.routeChanged
        }
        return .init(
            json: try Self.answer(message?["content"] as? String), returnedModel: returned,
            upstream: body["provider"] as? String,
            usage: .init(
                inputTokens: usage?["prompt_tokens"] as? Int, outputTokens: usage?["completion_tokens"] as? Int,
                reportedCostUSD: Self.text(usage?["cost"])),
            requestID: body["id"] as? String)
    }

    func catalogRequest(key: String, after cursor: String?) throws -> SecureHTTPRequest {
        .init(
            url: try Self.url("https://openrouter.ai/api/v1/models?supported_parameters=structured_outputs"),
            headers: headers(key))
    }

    func parseCatalog(_ response: SecureHTTPResponse) throws -> (models: [NativeAIModelDescriptor], next: String?) {
        let body = try requireSuccess(response)
        let models = (body["data"] as? [[String: Any]] ?? []).compactMap { item -> NativeAIModelDescriptor? in
            // A router alias picks a model at run time, so the reviewed model would not be the one that answers.
            guard let id = item["id"] as? String, !id.hasPrefix("openrouter/"), !id.hasPrefix("~"),
                (item["supported_parameters"] as? [String])?.contains("structured_outputs") == true
            else { return nil }
            let pricing = item["pricing"] as? [String: Any]
            return .init(
                id: id, displayName: item["name"] as? String ?? id, contextTokens: item["context_length"] as? Int,
                promptPriceUSD: Self.text(pricing?["prompt"]), completionPriceUSD: Self.text(pricing?["completion"]))
        }
        return (models, nil)
    }

    func accountRequest(key: String) throws -> SecureHTTPRequest {
        .init(url: try Self.url("https://openrouter.ai/api/v1/key"), headers: headers(key))
    }

    func parseAccount(_ response: SecureHTTPResponse, key: String) throws -> NativeAIAccountFacts {
        let data = try requireSuccess(response)["data"] as? [String: Any]
        return .init(
            suffix: Self.suffix(key), limitUSD: Self.text(data?["limit"]),
            remainingUSD: Self.text(data?["limit_remaining"]), usageUSD: Self.text(data?["usage"]))
    }

    /// The sign-in exchange: a single-use code and its verifier give a user-controlled key.
    func exchangeRequest(code: String, verifier: String) throws -> SecureHTTPRequest {
        .init(
            method: .post, url: try Self.url("https://openrouter.ai/api/v1/auth/keys"),
            headers: ["Content-Type": "application/json"],
            body: try Self.body(["code": code, "code_verifier": verifier, "code_challenge_method": "S256"]))
    }

    func parseExchange(_ response: SecureHTTPResponse) throws -> String {
        guard (200..<300).contains(response.status), let key = Self.object(response.data)["key"] as? String,
            !key.isEmpty
        else { throw NativeAIFailure.signInFailed }
        return key
    }

    func failure(status: Int, body: [String: Any]) -> NativeAIFailure {
        switch status {
        case 401: .keyRejected
        case 402: .creditExhausted
        case 403: .refused
        case 404: .modelUnavailable
        case 408: .timedOut
        case 429: .rateLimited
        case 503: .noPermittedEndpoint
        case 400..<500: .requestRejected
        default: .serverError
        }
    }

    /// The same slug, or the slug and a date such as `-20261001` or `-2026-10-01`. Another model with the same start,
    /// such as `-mini`, is not the same model.
    static func isSameModel(_ returned: String, requested: String) -> Bool {
        guard returned != requested else { return true }
        guard returned.hasPrefix(requested + "-") else { return false }
        let suffix = returned.dropFirst(requested.count + 1)
        return suffix.allSatisfy { $0.isASCII && ($0.isNumber || $0 == "-") } && suffix.filter(\.isNumber).count >= 4
    }
}
