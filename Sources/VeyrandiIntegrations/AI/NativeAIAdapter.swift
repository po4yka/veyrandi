import Foundation
import VeyrandiApplication

/// One provider's wire contract. Adapters are pure: they build requests and read responses, and the client sends
/// them. A key appears only in a header, never in a URL.
protocol NativeAIAdapter: Sendable {
    var provider: NativeAIProvider { get }
    func generation(_ request: NativeAIStructuredRequest, key: String) throws -> SecureHTTPRequest
    /// The answer of a successful generation body.
    func parseGeneration(body: [String: Any], headers: [String: String]) throws -> NativeAIStructuredResponse
    /// The answer text that one server-sent event of a streamed generation adds.
    func streamDelta(_ event: [String: Any]) -> String?
    /// The response that the events of a finished stream describe, in the form that `parseGeneration` reads.
    func streamResponse(_ events: [[String: Any]], text: String) throws -> [String: Any]
    /// The input-token count of a generation request, or nil when the provider has no count endpoint.
    func countRequest(_ request: NativeAIStructuredRequest, key: String) throws -> SecureHTTPRequest?
    func catalogRequest(key: String, after cursor: String?) throws -> SecureHTTPRequest
    func parseCatalog(_ response: SecureHTTPResponse) throws -> (models: [NativeAIModelDescriptor], next: String?)
    func accountRequest(key: String) throws -> SecureHTTPRequest
    func parseAccount(_ response: SecureHTTPResponse, key: String) throws -> NativeAIAccountFacts
    /// The failure of a non-success status, or of a success status whose body reports an error.
    func failure(status: Int, body: [String: Any]) -> NativeAIFailure
}

extension NativeAIAdapter {
    func parseGeneration(_ response: SecureHTTPResponse) throws -> NativeAIStructuredResponse {
        try parseGeneration(body: requireSuccess(response), headers: response.headers)
    }

    func countRequest(_ request: NativeAIStructuredRequest, key: String) throws -> SecureHTTPRequest? { nil }

    /// Both count endpoints answer with `input_tokens`.
    func parseCount(_ response: SecureHTTPResponse) throws -> Int {
        guard let count = try requireSuccess(response)["input_tokens"] as? Int, count >= 0 else {
            throw NativeAIFailure.invalidOutput
        }
        return count
    }

    static func url(_ text: String) throws -> URL {
        guard let url = URL(string: text) else { throw NativeAIFailure.requestRejected }
        return url
    }

    static func body(_ object: [String: Any]) throws -> Data {
        try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
    }

    static func schemaObject(_ schema: NativeJSONSchema) throws -> Any {
        try JSONSerialization.jsonObject(with: JSONEncoder().encode(schema))
    }

    /// The JSON object of a body, or an empty object for a body that is not a JSON object.
    static func object(_ data: Data) -> [String: Any] {
        (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
    }

    /// Throws the classified failure for a non-success status.
    func requireSuccess(_ response: SecureHTTPResponse) throws -> [String: Any] {
        let body = Self.object(response.data)
        guard (200..<300).contains(response.status) else { throw failure(status: response.status, body: body) }
        return body
    }

    static func suffix(_ key: String) -> String { String(key.suffix(4)) }

    /// The decimal text of a JSON number. `stringValue` prints 16 digits of a fraction, so 0.07 reads as
    /// 0.07000000000000001. The shortest text that gives the same value is the text of the provider for a number of
    /// up to 15 significant digits.
    static func text(_ value: Any?) -> String? {
        switch value {
        case let text as String: text
        case let number as NSNumber: CFNumberIsFloatType(number) ? "\(number.doubleValue)" : number.stringValue
        default: nil
        }
    }

    /// The JSON text of an answer. It must parse as a JSON object; the caller checks its meaning.
    static func answer(_ text: String?) throws -> Data {
        guard let text, let data = text.data(using: .utf8),
            (try? JSONSerialization.jsonObject(with: data)) is [String: Any]
        else { throw NativeAIFailure.invalidOutput }
        return data
    }
}
