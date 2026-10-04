import CostOfLifeApplication
import CostOfLifeCore

public enum FXLiveProviders {
    public static func make(
        source: FXSource, credentials: (any FXCredentialStore)? = nil,
        options: FXProviderOptions
    ) throws -> FXProviderClient {
        let limits = try FXTransportLimits(maximumBytes: source == .ecb ? 32_000_000 : 4_000_000)
        return FXProviderClient(
            source: source,
            dependencies: FXDependencies(transport: FXURLSessionTransport(limits: limits), credentials: credentials),
            options: options)
    }
    public static func all(
        credentials: (any FXCredentialStore)? = nil,
        options: FXProviderOptions
    ) throws -> [FXProviderClient] {
        try FXSource.allCases.map { try make(source: $0, credentials: credentials, options: options) }
    }
}
