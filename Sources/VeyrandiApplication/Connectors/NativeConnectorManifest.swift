public import Foundation
import VeyrandiCore

/// Read datasets, not provider execution permissions.
public enum NativeSourceReadScope: String, Codable, Hashable, Sendable, CaseIterable {
    case accounts, balances, transactions, holdings, trades, transfers, fees, income
}
public enum NativeSourceAuthentication: String, Codable, Hashable, Sendable { case oauth, restrictedAPIKey }

public struct NativeConnectorManifest: Hashable, Codable, Sendable {
    public let id: String
    public let revision: String
    public let recipient: String
    public let regions: Set<String>
    public let scopes: Set<NativeSourceReadScope>
    public let origins: Set<URL>
    public let callback: URL
    public let authentication: NativeSourceAuthentication
    public let enabled: Bool
    public let requiresOperatorBackend: Bool

    public init(
        identity: NativeConnectorIdentity, capabilities: NativeConnectorCapabilities,
        transport: NativeConnectorTransport
    ) throws {
        let id = identity.id, revision = identity.revision, recipient = identity.recipient
        let regions = capabilities.regions, scopes = capabilities.scopes
        let enabled = capabilities.enabled, requiresOperatorBackend = capabilities.requiresOperatorBackend
        let origins = transport.origins, callback = transport.callback, authentication = transport.authentication
        guard !id.isEmpty, id.count <= 128, id.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-") }),
            !revision.isEmpty, revision.count <= 128, !recipient.isEmpty, recipient.count <= 256,
            !scopes.isEmpty, scopes.contains(.accounts), !origins.isEmpty, origins.count <= 8,
            origins.allSatisfy(Self.isOrigin), callback.scheme == "https",
            callback.user == nil, callback.password == nil, callback.fragment == nil, callback.query == nil,
            origins.contains(where: { $0.host == callback.host && $0.port == callback.port })
        else { throw DomainValidationError.invalidValue("connector manifest") }
        let eligibility = try SourceEligibility(
            regionCodes: regions, availability: requiresOperatorBackend ? .unavailable : .supported,
            requiresOperatorBackend: requiresOperatorBackend)
        self.id = id; self.revision = revision; self.recipient = recipient; self.regions = eligibility.regionCodes
        self.scopes = scopes; self.origins = origins; self.callback = callback; self.authentication = authentication
        self.enabled = enabled; self.requiresOperatorBackend = requiresOperatorBackend
    }
    public func supports(region: String, scopes selected: Set<NativeSourceReadScope>) -> Bool {
        enabled && !requiresOperatorBackend && regions.contains(region.uppercased())
            && !selected.isEmpty && selected.isSubset(of: scopes)
    }
    private static func isOrigin(_ url: URL) -> Bool {
        url.scheme == "https" && url.host != nil && url.user == nil && url.password == nil
            && url.query == nil && url.fragment == nil && (url.path.isEmpty || url.path == "/")
            && (url.port == nil || url.port == 443)
    }
}

public struct NativeConnectorRegistry: Sendable {
    private let adapters: [String: any NativeSourceAdapter]
    private let manifests: [String: NativeConnectorManifest]
    public init(adapters: [any NativeSourceAdapter] = []) throws {
        var registered: [String: any NativeSourceAdapter] = [:]
        var descriptions: [String: NativeConnectorManifest] = [:]
        for adapter in adapters {
            let manifest = adapter.manifest
            try manifest.requireValid()
            guard registered[manifest.id] == nil else { throw DomainValidationError.duplicateIdentity }
            registered[manifest.id] = adapter; descriptions[manifest.id] = manifest
        }
        self.adapters = registered; manifests = descriptions
    }
    public func discovery(region: String, scopes: Set<NativeSourceReadScope>) -> [NativeConnectorManifest] {
        manifests.values.filter { manifest in
            adapters[manifest.id]?.manifest == manifest && manifest.supports(region: region, scopes: scopes)
        }.sorted { $0.id < $1.id }
    }
    public func adapter(id: String) throws -> any NativeSourceAdapter {
        guard let adapter = adapters[id] else { throw DomainValidationError.missingReference("connector") }
        guard adapter.manifest == manifests[id] else { throw DomainValidationError.conflict }
        return adapter
    }
}

extension NativeConnectorManifest {
    func requireValid() throws {
        let checked = try Self(
            identity: .init(id: id, revision: revision, recipient: recipient),
            capabilities: .init(
                regions: regions, scopes: scopes, enabled: enabled,
                requiresOperatorBackend: requiresOperatorBackend),
            transport: .init(origins: origins, callback: callback, authentication: authentication))
        guard checked == self else { throw DomainValidationError.invalidValue("manifest representation") }
    }
}

public struct NativeConnectorIdentity: Sendable {
    public let id: String
    public let revision: String
    public let recipient: String
    public init(id: String, revision: String, recipient: String) {
        self.id = id; self.revision = revision; self.recipient = recipient
    }
}
public struct NativeConnectorCapabilities: Sendable {
    public let regions: Set<String>
    public let scopes: Set<NativeSourceReadScope>
    public let enabled: Bool
    public let requiresOperatorBackend: Bool
    public init(
        regions: Set<String>, scopes: Set<NativeSourceReadScope>, enabled: Bool = true,
        requiresOperatorBackend: Bool = false
    ) {
        self.regions = regions; self.scopes = scopes; self.enabled = enabled
        self.requiresOperatorBackend = requiresOperatorBackend
    }
}
public struct NativeConnectorTransport: Sendable {
    public let origins: Set<URL>
    public let callback: URL
    public let authentication: NativeSourceAuthentication
    public init(origins: Set<URL>, callback: URL, authentication: NativeSourceAuthentication) {
        self.origins = origins; self.callback = callback; self.authentication = authentication
    }
}
