public import VeyrandiApplication
public import VeyrandiCore

public enum FXLiveProviders {
    public static func make(
        source: FXSource, credentials: (any FXCredentialStore)? = nil,
        options: FXProviderOptions
    ) throws -> FXProviderClient {
        try client(source: source, transport: transport(for: source), credentials: credentials, options: options)
    }
    /// One transport, and so one URL session, serves every source that has the same size limit.
    public static func all(
        credentials: (any FXCredentialStore)? = nil,
        options: FXProviderOptions
    ) throws -> [FXProviderClient] {
        var transports: [Int: SecureURLSessionTransport] = [:]
        return try FXSource.allCases.map { source in
            let limit = FXResponseLimit.bytes(for: source)
            let shared = try transports[limit] ?? transport(for: source)
            transports[limit] = shared
            return client(source: source, transport: shared, credentials: credentials, options: options)
        }
    }
    private static func transport(for source: FXSource) throws -> SecureURLSessionTransport {
        SecureURLSessionTransport(limits: try SecureTransportLimits(maximumBytes: FXResponseLimit.bytes(for: source)))
    }
    private static func client(
        source: FXSource, transport: SecureURLSessionTransport, credentials: (any FXCredentialStore)?,
        options: FXProviderOptions
    ) -> FXProviderClient {
        FXProviderClient(
            source: source, dependencies: FXDependencies(transport: transport, credentials: credentials),
            options: options)
    }
}
