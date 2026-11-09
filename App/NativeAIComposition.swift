import Foundation
import VeyrandiApplication
import VeyrandiIntegrations
import VeyrandiPersistence
import VeyrandiUI

/// The person's own AI providers: keys in the Keychain, one client, and one router that reads the choice of
/// Settings > AI analysis for Ask AI and AI-assisted entry.
enum NativeAIComposition {
    struct Stack {
        let service: any NativeAIService
        let router: NativeAIRouter
        let settings: NativeAISettingsSession
        let capture: NativeCaptureServices
        let analysis: NativeAnalysisSession
    }

    /// One router for Ask AI and AI-assisted entry, with the settings session that changes its choice.
    @MainActor
    static func stack(
        preferences: SwiftDataAIPreferencesStore, ledger repository: NativeLocalServices
    ) throws -> Stack {
        let onDevice = NativeAnalysisComposition.model()
        let service: any NativeAIService
        #if DEBUG
            if let controlled = NativeAITestComposition.service(ProcessInfo.processInfo.arguments) {
                service = controlled
            } else {
                service = try NativeAIClient.live()
            }
        #else
            service = try NativeAIClient.live()
        #endif
        // Each answer is priced and added to the total of its month before it reaches Ask AI or capture.
        let metered = NativeAIMeteredService(service, store: preferences)
        let router = NativeAIRouter(preferences: preferences, service: metered, onDevice: onDevice)
        return Stack(
            service: metered, router: router, settings: NativeAISettingsSession(store: preferences, service: service),
            capture: NativeCaptureComposition.services(cloud: router),
            analysis: NativeAnalysisSession(
                service: NativeAnalysisService(
                    repository: repository.ledger, model: router, history: repository.history)))
    }
}

#if DEBUG
    /// A provider double for an isolated UI test: `-native-test-ai <mode>` with `-native-test-store`, where the mode
    /// is ready, keyRejected, credit, lostCharge or slowStream. Keys stay in memory, and no request leaves the device.
    enum NativeAITestComposition {
        /// `lostCharge` times out every generation; the OpenRouter key's usage grows by 0.0375 USD at each read.
        enum Mode: String { case ready, keyRejected, credit, lostCharge, slowStream }

        static func service(_ arguments: [String]) -> (any NativeAIService)? {
            guard let store = arguments.firstIndex(of: "-native-test-store"),
                arguments.indices.contains(store + 1), UUID(uuidString: arguments[store + 1]) != nil,
                let flag = arguments.firstIndex(of: "-native-test-ai"), arguments.indices.contains(flag + 1),
                let mode = Mode(rawValue: arguments[flag + 1])
            else { return nil }
            return NativeAIClient(transport: NativeAITestTransport(mode: mode), keys: NativeAITestKeys())
        }
    }

    /// The usage of a test key: 1.25 USD, then 0.0375 USD more at each read.
    private final class NativeAITestUsage: @unchecked Sendable {
        private let lock = NSLock()
        private var reads = 0
        /// An exact decimal, so the JSON text holds no binary rounding.
        func next() -> NSDecimalNumber {
            lock.lock()
            defer { lock.unlock() }
            reads += 1
            let posix = Locale(identifier: "en_US_POSIX")
            let start = Decimal(string: "1.25", locale: posix) ?? 0
            let step = Decimal(string: "0.0375", locale: posix) ?? 0
            return NSDecimalNumber(decimal: start + step * Decimal(reads - 1))
        }
    }

    private actor NativeAITestKeys: NativeAIKeyStore {
        private var keys: [NativeAIProvider: String] = [:]
        func key(for provider: NativeAIProvider) -> String? { keys[provider] }
        func save(_ key: String, for provider: NativeAIProvider) { keys[provider] = key }
        func remove(for provider: NativeAIProvider) { keys[provider] = nil }
    }

    /// Answers like each provider. Generation selects every fact by kind, and capture proposes nothing, so the
    /// exact parser result stays.
    private struct NativeAITestTransport: SecureHTTPTransport {
        let mode: NativeAITestComposition.Mode
        let usageReads = NativeAITestUsage()

        func send(_ request: SecureHTTPRequest) async throws -> SecureHTTPResponse {
            let host = request.url.host ?? ""
            if mode == .keyRejected { return reply(401, ["error": ["type": "authentication_error"]]) }
            if mode == .lostCharge, request.url.path == "/api/v1/key" {
                return reply(200, ["data": ["limit": 10, "limit_remaining": 9.5, "usage": usageReads.next()]])
            }
            if request.method == .get { return reply(200, Self.catalog(host: host, path: request.url.path)) }
            if mode == .lostCharge, !request.url.path.hasSuffix("input_tokens") { throw SecureHTTPError.timedOut }
            if mode == .credit {
                return host == "api.openai.com"
                    ? reply(429, ["error": ["code": "insufficient_quota"]])
                    : reply(402, ["type": "error", "error": ["type": "billing_error"]])
            }
            let body = (try? JSONSerialization.jsonObject(with: request.body ?? Data())) as? [String: Any] ?? [:]
            let model = body["model"] as? String ?? ""
            if request.url.path.hasSuffix("input_tokens") || request.url.path.hasSuffix("count_tokens") {
                return reply(200, ["input_tokens": 321])
            }
            let answer = Self.answer(body)
            guard body["stream"] as? Bool == true else {
                return reply(200, Self.generation(host: host, model: model, answer: answer))
            }
            return SecureHTTPResponse(
                status: 200, data: Data(Self.events(host: host, model: model, answer: answer).joined().utf8),
                headers: ["content-type": "text/event-stream"])
        }

        /// A streamed generation arrives event by event; `slowStream` waits after the first complete sentence,
        /// so a test can see the provisional text.
        func send(
            _ request: SecureHTTPRequest, received: @escaping @Sendable (Data) -> Void
        ) async throws -> SecureHTTPResponse {
            let response = try await send(request)
            guard response.headers["content-type"] == "text/event-stream",
                let text = String(data: response.data, encoding: .utf8)
            else {
                received(response.data)
                return response
            }
            var waited = false
            for event in text.components(separatedBy: "\n\n") where !event.isEmpty {
                received(Data((event + "\n\n").utf8))
                if mode == .slowStream, !waited, event.contains("evidence") {
                    waited = true
                    try await Task.sleep(for: .seconds(4))
                }
            }
            return response
        }

        /// The events of each provider: the answer in two text deltas, then the final event with the usage.
        private static func events(host: String, model: String, answer: String) -> [String] {
            let split = answer.range(of: "]}").map(\.upperBound) ?? answer.endIndex
            let parts = [String(answer[..<split]), String(answer[split...])]
            let final = generation(host: host, model: model, answer: answer)
            let items: [[String: Any]]
            switch host {
            case "api.openai.com":
                items =
                    parts.map { ["type": "response.output_text.delta", "delta": $0] }
                    + [["type": "response.completed", "response": final]]
            case "api.anthropic.com":
                items =
                    [["type": "message_start", "message": ["model": model, "usage": ["input_tokens": 321]]]]
                    + parts.map { ["type": "content_block_delta", "delta": ["type": "text_delta", "text": $0]] }
                    + [["type": "message_delta", "delta": ["stop_reason": "end_turn"], "usage": ["output_tokens": 40]]]
            default:
                items =
                    parts.map { ["model": model, "choices": [["delta": ["content": $0]]]] }
                    + [
                        [
                            "model": model, "provider": "Test", "choices": [["delta": [:], "finish_reason": "stop"]],
                            "usage": final["usage"] ?? [:],
                        ]
                    ]
            }
            return items.map { item in
                let data = (try? JSONSerialization.data(withJSONObject: item)) ?? Data()
                return "data: " + (String(data: data, encoding: .utf8) ?? "{}") + "\n\n"
            }
        }

        private static func catalog(host: String, path: String) -> [String: Any] {
            let structured = ["structured_outputs": true]
            switch (host, path) {
            case ("api.openai.com", _): return ["data": [["id": "gpt-6.1-terra"], ["id": "gpt-6-astra"]]]
            case ("api.anthropic.com", _):
                let model: [String: Any] = [
                    "id": "claude-haiku-5-5", "display_name": "Claude Haiku 5.5", "capabilities": structured,
                ]
                return ["data": [model], "has_more": false]
            case (_, "/api/v1/key"): return ["data": ["limit": 10, "limit_remaining": 9.5]]
            default:
                let model: [String: Any] = [
                    "id": "anthropic/claude-haiku-5-5", "name": "Claude Haiku 5.5",
                    "supported_parameters": ["structured_outputs"],
                ]
                return ["data": [model]]
            }
        }

        private static func generation(host: String, model: String, answer: String) -> [String: Any] {
            switch host {
            case "api.openai.com":
                let content = [["type": "output_text", "text": answer]]
                return [
                    "status": "completed", "model": model, "output": [["type": "message", "content": content]],
                    "usage": ["input_tokens": 321, "output_tokens": 40],
                ]
            case "api.anthropic.com":
                return [
                    "stop_reason": "end_turn", "model": model, "content": [["type": "text", "text": answer]],
                    "usage": ["input_tokens": 321, "output_tokens": 40],
                ]
            default:
                let choice: [String: Any] = ["finish_reason": "stop", "message": ["content": answer]]
                let usage: [String: Any] = ["prompt_tokens": 321, "completion_tokens": 40, "cost": 0.0002]
                return ["model": model, "provider": "Test", "choices": [choice], "usage": usage]
            }
        }

        /// Ask AI gets every allowed fact grouped by kind; capture gets no proposal.
        private static func answer(_ body: [String: Any]) -> String {
            let messages = body["messages"] as? [[String: Any]] ?? []
            let input = body["input"] as? String ?? messages.last?["content"] as? String ?? "{}"
            let prompt = (try? JSONSerialization.jsonObject(with: Data(input.utf8))) as? [String: Any] ?? [:]
            if prompt["question"] as? String == "spending" { return spendingAnswer(prompt) }
            // A free question names the first value and proposes nothing.
            if let values = prompt["values"] as? [[String: Any]], let first = values.first?["id"] as? String {
                let reply: [String: Any] = [
                    "sentences": [["text": "The first value is {\(first)}.", "evidence": [first]]], "changes": [],
                ]
                let data = (try? JSONSerialization.data(withJSONObject: reply)) ?? Data()
                return String(data: data, encoding: .utf8) ?? "{}"
            }
            guard let facts = prompt["facts"] as? [[String: String]] else { return #"{"passages":[]}"# }
            let allowed: Set<String> =
                switch prompt["question"] as? String {
                case "deficits": ["deficit"]
                case "missingBalances": ["beforeOpening", "missingOpening"]
                default: ["balance", "deficit", "beforeOpening", "missingOpening"]
                }
            let sections: [(String, Set<String>)] = [
                ("balances", ["balance"]), ("needsReview", ["deficit"]),
                ("coverage", ["beforeOpening", "missingOpening"]),
            ]
            let blocks = sections.compactMap { section, kinds -> [String: Any]? in
                let ids = facts.filter { kinds.contains($0["kind"] ?? "") && allowed.contains($0["kind"] ?? "") }
                    .compactMap { $0["id"] }
                return ids.isEmpty ? nil : ["section": section, "factIDs": ids]
            }
            let data = (try? JSONSerialization.data(withJSONObject: ["blocks": blocks])) ?? Data()
            return String(data: data, encoding: .utf8) ?? "{}"
        }

        /// The five largest increases are drivers and the five largest decreases are offsets.
        private static func spendingAnswer(_ prompt: [String: Any]) -> String {
            let facts = (prompt["facts"] as? [[String: Any]] ?? []).sorted {
                ($0["rank"] as? Int ?? 0) < ($1["rank"] as? Int ?? 0)
            }
            let pairs = [("drivers", "increase"), ("offsets", "decrease")]
            let blocks = pairs.compactMap { pair -> [String: Any]? in
                let ids = facts.filter { $0["kind"] as? String == pair.1 }.compactMap { $0["id"] as? String }
                return ids.isEmpty ? nil : ["section": pair.0, "factIDs": Array(ids.prefix(5))]
            }
            let data = (try? JSONSerialization.data(withJSONObject: ["blocks": blocks])) ?? Data()
            return String(data: data, encoding: .utf8) ?? "{}"
        }

        private func reply(_ status: Int, _ value: [String: Any]) -> SecureHTTPResponse {
            SecureHTTPResponse(status: status, data: (try? JSONSerialization.data(withJSONObject: value)) ?? Data())
        }
    }
#endif
