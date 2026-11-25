import CryptoKit
public import Foundation

public struct NativeOpenRouterSignIn: Hashable, Sendable {
    public static let callbackScheme = "veyrandi"
    public static let callbackHost = "openrouter-auth"
    public let verifier: String
    public let state: String

    public init() {
        verifier = Self.randomText(bytes: 48)
        state = Self.randomText(bytes: 24)
    }

    init(verifier: String, state: String) { self.verifier = verifier; self.state = state }

    public var challenge: String {
        Self.base64URL(Data(SHA256.hash(data: Data(verifier.utf8))))
    }

    public var authorizationURL: URL {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "openrouter.ai"
        components.path = "/auth"
        components.queryItems = [
            .init(name: "callback_url", value: "\(Self.callbackScheme)://\(Self.callbackHost)"),
            .init(name: "code_challenge", value: challenge),
            .init(name: "code_challenge_method", value: "S256"),
            .init(name: "state", value: state),
        ]
        return components.url ?? URL(fileURLWithPath: "/")
    }

    public func code(from callback: URL) -> String? {
        guard let components = URLComponents(url: callback, resolvingAgainstBaseURL: false),
            components.scheme == Self.callbackScheme, components.host == Self.callbackHost
        else { return nil }
        let items = components.queryItems ?? []
        guard items.first(where: { $0.name == "state" })?.value == state else { return nil }
        guard let code = items.first(where: { $0.name == "code" })?.value, !code.isEmpty, code.count <= 512 else {
            return nil
        }
        return code
    }

    private static func randomText(bytes count: Int) -> String {
        var generator = SystemRandomNumberGenerator()
        return base64URL(Data((0..<count).map { _ in UInt8.random(in: .min ... .max, using: &generator) }))
    }

    static func base64URL(_ data: Data) -> String {
        data.base64EncodedString().replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}
