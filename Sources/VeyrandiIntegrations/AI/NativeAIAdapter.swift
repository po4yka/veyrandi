import Foundation
import VeyrandiApplication

protocol NativeAIAdapter: Sendable {
    var provider: NativeAIProvider { get }
    func generation(_ request: NativeAIStructuredRequest, key: String) throws -> SecureHTTPRequest
    func parseGeneration(body: [String: Any], headers: [String: String]) throws -> NativeAIStructuredResponse
    func streamDelta(_ event: [String: Any]) -> String?
    func streamResponse(_ events: [[String: Any]], text: String) throws -> [String: Any]
    func countRequest(_ request: NativeAIStructuredRequest, key: String) throws -> SecureHTTPRequest?
    func catalogRequest(key: String, after cursor: String?) throws -> SecureHTTPRequest
    func parseCatalog(_ response: SecureHTTPResponse) throws -> (models: [NativeAIModelDescriptor], next: String?)
    func accountRequest(key: String) throws -> SecureHTTPRequest
    func parseAccount(_ response: SecureHTTPResponse, key: String) throws -> NativeAIAccountFacts
    func failure(status: Int, body: [String: Any]) -> NativeAIFailure
}

extension NativeAIAdapter {
    func parseGeneration(_ response: SecureHTTPResponse) throws -> NativeAIStructuredResponse {
        try parseGeneration(body: requireSuccess(response), headers: response.headers)
    }

    func countRequest(_ request: NativeAIStructuredRequest, key: String) throws -> SecureHTTPRequest? { nil }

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

    static func object(_ data: Data) -> [String: Any] { NativeAIJSON.object(data) ?? [:] }

    func requireSuccess(_ response: SecureHTTPResponse) throws -> [String: Any] {
        let body = Self.object(response.data)
        guard (200..<300).contains(response.status) else { throw failure(status: response.status, body: body) }
        return body
    }

    func decodeModelList<T: Decodable>(_ type: T.Type, from response: SecureHTTPResponse) throws -> T {
        guard (200..<300).contains(response.status) else {
            throw failure(status: response.status, body: Self.object(response.data))
        }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        do {
            return try decoder.decode(type, from: response.data)
        } catch {
            throw NativeAIFailure.invalidOutput
        }
    }

    static func suffix(_ key: String) -> String { String(key.suffix(4)) }

    static func text(_ value: Any?) -> String? {
        switch value {
        case let text as String: text
        case let number as NSNumber: CFNumberIsFloatType(number) ? "\(number.doubleValue)" : number.stringValue
        default: nil
        }
    }

    static func answer(_ text: String?) throws -> Data {
        guard let text, let data = text.data(using: .utf8) else { throw NativeAIFailure.invalidOutput }
        do {
            guard try JSONSerialization.jsonObject(with: data) is [String: Any] else {
                throw NativeAIFailure.invalidOutput
            }
        } catch {
            throw NativeAIFailure.invalidOutput
        }
        return data
    }
}
