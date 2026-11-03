public import Foundation
public import VeyrandiApplication
public import VeyrandiCore

public struct FXDependencies: Sendable {
    public let transport: any SecureHTTPTransport
    public let credentials: (any FXCredentialStore)?
    public let now: @Sendable () -> Date
    public init(
        transport: any SecureHTTPTransport, credentials: (any FXCredentialStore)? = nil,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.transport = transport; self.credentials = credentials; self.now = now
    }
}

public struct FXProviderOptions: Sendable {
    public let treasuryMappings: [String: String]
    public let tbcSandbox: Bool
    public let maximumRequests: Int
    public init(treasuryMappings: [String: String] = [:], tbcSandbox: Bool = false, maximumRequests: Int = 32) throws {
        guard (1...366).contains(maximumRequests) else { throw FXError.invalidRequest }
        for code in treasuryMappings.values { _ = try Currency(code: code) }
        self.treasuryMappings = treasuryMappings; self.tbcSandbox = tbcSandbox; self.maximumRequests = maximumRequests
    }
}

public struct FXProviderClient: FXRateProvider {
    public let source: FXSource
    let dependencies: FXDependencies
    let options: FXProviderOptions
    public init(source: FXSource, dependencies: FXDependencies, options: FXProviderOptions) {
        self.source = source; self.dependencies = dependencies; self.options = options
    }
}

/// The single source of the response size limits that the transport, the status check and the parsers share.
enum FXResponseLimit {
    static let standard = SecureTransportLimits.standardMaximumBytes
    static let ecb = SecureTransportLimits.largestMaximumBytes
    static func bytes(for source: FXSource) -> Int { source == .ecb ? ecb : standard }
}

extension FXError {
    /// A rate read reports every network failure as a transport failure.
    init(_ error: SecureHTTPError) {
        switch error {
        case .invalidRequest: self = .invalidRequest
        case .responseTooLarge: self = .responseTooLarge
        case .invalidResponse: self = .invalidResponse
        case .transport, .timedOut, .offline: self = .transport
        }
    }
}
