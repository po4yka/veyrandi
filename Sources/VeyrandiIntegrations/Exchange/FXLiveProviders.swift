public import Foundation
public import VeyrandiApplication
public import VeyrandiCore

public enum FXLiveProviders {
    public static func make(
        source: FXSource, credentials: (any FXCredentialStore)? = nil,
        options: FXProviderOptions, now: @escaping @Sendable () -> Date
    ) throws -> FXProviderClient {
        try client(
            source: source, transport: transport(for: source), credentials: credentials, options: options, now: now)
    }
    public static func all(
        credentials: (any FXCredentialStore)? = nil,
        options: FXProviderOptions, now: @escaping @Sendable () -> Date
    ) throws -> [FXProviderClient] {
        var transports: [Int: SecureURLSessionTransport] = [:]
        return try FXSource.allCases.map { source in
            let limit = FXResponseLimit.bytes(for: source)
            let shared = try transports[limit] ?? transport(for: source)
            transports[limit] = shared
            return client(source: source, transport: shared, credentials: credentials, options: options, now: now)
        }
    }
    private static func transport(for source: FXSource) throws -> SecureURLSessionTransport {
        SecureURLSessionTransport(limits: try SecureTransportLimits(maximumBytes: FXResponseLimit.bytes(for: source)))
    }
    private static func client(
        source: FXSource, transport: SecureURLSessionTransport, credentials: (any FXCredentialStore)?,
        options: FXProviderOptions, now: @escaping @Sendable () -> Date
    ) -> FXProviderClient {
        FXProviderClient(
            source: source, dependencies: FXDependencies(transport: transport, credentials: credentials, now: now),
            options: options)
    }
}
