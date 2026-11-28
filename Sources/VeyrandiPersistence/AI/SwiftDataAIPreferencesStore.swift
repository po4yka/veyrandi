public import Foundation
import SwiftData
import Synchronization
public import VeyrandiApplication
public import VeyrandiCore

@Model
final class StoredAIPreferences {
    @Attribute(.unique) var id: String
    var contents: Data
    init(id: String, contents: Data) { self.id = id; self.contents = contents }
}

public actor SwiftDataAIPreferencesStore: NativeAIPreferencesStore {
    private static let preferencesID = "ai-preferences"
    private var container: ModelContainer?
    private let storeURL: URL
    private let storageAllowsSave: Bool
    private let gate: LedgerStoreGate

    public init(storeURL: URL, storageAllowsSave: Bool = true) {
        gate = LedgerStoreGate.forStore(storeURL)
        self.storeURL = storeURL
        self.storageAllowsSave = storageAllowsSave
    }

    public func read() async throws -> NativeAIPreferences {
        try gate.criticalSection.withLock { _ in
            guard let row = try row(Self.preferencesID, in: makeContext()) else { return NativeAIPreferences() }
            return try JSONDecoder().decode(AIWirePreferences.self, from: row.contents).value()
        }
    }

    public func save(_ value: NativeAIPreferences, expectedRevision: Revision) async throws -> NativeAIPreferences {
        try gate.criticalSection.withLock { _ in
            try Task.checkCancellation()
            let context = try makeContext()
            let preferencesRow = try row(Self.preferencesID, in: context)
            let current = try preferencesRow.map {
                try JSONDecoder().decode(AIWirePreferences.self, from: $0.contents).value()
            }
            guard value.revision == expectedRevision, (current?.revision ?? .initial) == expectedRevision else {
                throw DomainValidationError.conflict
            }
            let accepted = value.withRevision(try expectedRevision.advanced())
            let wire = AIWirePreferences(accepted)
            _ = try wire.value()
            let bytes = try JSONEncoder().encode(wire)
            for provider in NativeAIProvider.allCases
            where current?.credentials[provider]?.handle != accepted.credentials[provider]?.handle {
                if let catalogRow = try row(Self.catalogID(provider), in: context) { context.delete(catalogRow) }
            }
            if let preferencesRow {
                preferencesRow.contents = bytes
            } else {
                context.insert(StoredAIPreferences(id: Self.preferencesID, contents: bytes))
            }
            do { try Task.checkCancellation(); try context.save() } catch { context.rollback(); throw error }
            return accepted
        }
    }

    public func catalog(for provider: NativeAIProvider, matching handle: UUID?) async throws -> NativeAIModelCatalog? {
        try gate.criticalSection.withLock { _ in
            guard let row = try row(Self.catalogID(provider), in: makeContext()) else { return nil }
            let catalog = try JSONDecoder().decode(NativeAIModelCatalog.self, from: row.contents)
            guard catalog.provider == provider else { throw LedgerPersistenceError.invalidArchive }
            return catalog.credentialHandle == handle ? catalog : nil
        }
    }

    public func saveCatalog(_ catalog: NativeAIModelCatalog) async throws -> NativeAIModelCatalog {
        try gate.criticalSection.withLock { _ in
            let context = try makeContext()
            let preferenceRow = try row(Self.preferencesID, in: context)
            let current = try preferenceRow.map {
                try JSONDecoder().decode(AIWirePreferences.self, from: $0.contents).value()
            }
            guard current?.credentials[catalog.provider]?.handle == catalog.credentialHandle else {
                throw DomainValidationError.conflict
            }
            let existing = try row(Self.catalogID(catalog.provider), in: context)
            var storedCatalog: NativeAIModelCatalog?
            if let existing {
                do {
                    storedCatalog = try JSONDecoder().decode(NativeAIModelCatalog.self, from: existing.contents)
                } catch {
                    NativeFailureLog.record("Decode the stored model catalog", error)
                }
            }
            if let stored = storedCatalog,
                stored.provider == catalog.provider, stored.credentialHandle == catalog.credentialHandle,
                stored.fetchedAt >= catalog.fetchedAt
            {
                return stored
            }
            let bytes = try JSONEncoder().encode(catalog)
            if let existing {
                existing.contents = bytes
            } else {
                context.insert(StoredAIPreferences(id: Self.catalogID(catalog.provider), contents: bytes))
            }
            do { try context.save() } catch { context.rollback(); throw error }
            return catalog
        }
    }

    public func usageTotal(
        for provider: NativeAIProvider, month: NativeAIUsageMonth
    ) async throws -> NativeAIUsageTotal? {
        try gate.criticalSection.withLock { _ in
            try row(Self.usageID(provider, month), in: makeContext()).map {
                try JSONDecoder().decode(AIWireUsageTotal.self, from: $0.contents).value()
            }
        }
    }

    public func recordUsage(
        _ usage: NativeAIUsage, provider: NativeAIProvider, month: NativeAIUsageMonth
    ) async throws {
        try gate.criticalSection.withLock { _ in
            let context = try makeContext()
            try change(provider, month, in: context) { $0.add(usage) }
            do { try context.save() } catch { context.rollback(); throw error }
        }
    }

    public func recordUnknownCharge(
        approximateUSD: Decimal?, provider: NativeAIProvider, month: NativeAIUsageMonth
    ) async throws {
        try gate.criticalSection.withLock { _ in
            let context = try makeContext()
            try change(provider, month, in: context) {
                $0.unknownRequests += 1
                $0.approximateUnknownUSD += approximateUSD ?? 0
            }
            do { try context.save() } catch { context.rollback(); throw error }
        }
    }

    public func hold(
        _ estimate: Decimal, provider: NativeAIProvider, month: NativeAIUsageMonth, limit: Decimal
    ) async throws -> Bool {
        try gate.criticalSection.withLock { _ in
            let context = try makeContext()
            var used: Decimal = 0
            for each in NativeAIProvider.allCases {
                guard let row = try row(Self.usageID(each, month), in: context) else { continue }
                let total = try JSONDecoder().decode(AIWireUsageTotal.self, from: row.contents).value()
                used += total.chargeUSD + total.heldUSD
            }
            guard used + estimate <= limit else { return false }
            try change(provider, month, in: context) { $0.heldUSD += estimate }
            do { try context.save() } catch { context.rollback(); throw error }
            return true
        }
    }

    public func release(
        _ estimate: Decimal, provider: NativeAIProvider, month: NativeAIUsageMonth
    ) async throws {
        try gate.criticalSection.withLock { _ in
            let context = try makeContext()
            try change(provider, month, in: context) { $0.heldUSD = max(0, $0.heldUSD - estimate) }
            do { try context.save() } catch { context.rollback(); throw error }
        }
    }

    private func change(
        _ provider: NativeAIProvider, _ month: NativeAIUsageMonth, in context: ModelContext,
        _ edit: (inout NativeAIUsageTotal) -> Void
    ) throws {
        let id = Self.usageID(provider, month)
        let row = try row(id, in: context)
        var total =
            try row.map { try JSONDecoder().decode(AIWireUsageTotal.self, from: $0.contents).value() }
            ?? NativeAIUsageTotal()
        edit(&total)
        let wire = AIWireUsageTotal(total)
        _ = try wire.value()
        let bytes = try JSONEncoder().encode(wire)
        if let row { row.contents = bytes } else { context.insert(StoredAIPreferences(id: id, contents: bytes)) }
    }

    private static func catalogID(_ provider: NativeAIProvider) -> String { "ai-catalog." + provider.rawValue }
    private static func usageID(_ provider: NativeAIProvider, _ month: NativeAIUsageMonth) -> String {
        "ai-usage." + provider.rawValue + "." + month.key
    }

    private func makeContext() throws -> ModelContext {
        let opened: ModelContainer
        if let container {
            opened = container
        } else {
            let schema = Schema([StoredAIPreferences.self])
            let configuration = ModelConfiguration(
                "AIPreferences", schema: schema, url: storeURL, allowsSave: storageAllowsSave, cloudKitDatabase: .none)
            opened = try ModelContainer(for: schema, configurations: [configuration])
            container = opened
        }
        let context = ModelContext(opened)
        context.autosaveEnabled = false
        return context
    }

    private func row(_ id: String, in context: ModelContext) throws -> StoredAIPreferences? {
        let rows = try context.fetch(FetchDescriptor<StoredAIPreferences>(predicate: #Predicate { $0.id == id }))
        guard rows.count <= 1 else { throw LedgerPersistenceError.invalidArchive }
        return rows.first
    }
}

struct AIWirePreferences: Codable {
    struct Credential: Codable {
        let provider: NativeAIProvider
        let handle: UUID
        let suffix: String
        let origin: NativeAIKeyOrigin
        let validatedAt: Date
    }

    struct Review: Codable {
        let id: UUID
        let space: UUID
        let name: String
        let cadence: String
        let paused: Bool
    }

    let format: String
    let route: String
    let models: [String: String]
    let reviewsBeforeSending: Bool
    let credentials: [Credential]
    let reviews: [Review]
    let monthlyLimitUSD: String?
    let revision: UInt64

    init(_ value: NativeAIPreferences) {
        format = "veyrandi-ai-preferences"
        switch value.route {
        case .off: route = "off"
        case .onDevice: route = "on-device"
        case .cloud(let provider): route = provider.rawValue
        }
        models = Dictionary(uniqueKeysWithValues: value.models.map { ($0.key.rawValue, $0.value) })
        reviewsBeforeSending = value.reviewsBeforeSending
        credentials = value.credentials.map {
            .init(
                provider: $0.key, handle: $0.value.handle, suffix: $0.value.suffix, origin: $0.value.origin,
                validatedAt: $0.value.validatedAt)
        }.sorted { $0.provider.rawValue < $1.provider.rawValue }
        reviews = value.reviews.map {
            .init(id: $0.id, space: $0.spaceID.rawValue, name: $0.name, cadence: $0.cadence.rawValue, paused: $0.paused)
        }
        monthlyLimitUSD = value.monthlyLimitUSD.map {
            NSDecimalNumber(decimal: $0).description(withLocale: Locale(identifier: "en_US_POSIX"))
        }
        revision = value.revision.rawValue
    }

    func value() throws -> NativeAIPreferences {
        guard format == "veyrandi-ai-preferences" else { throw LedgerPersistenceError.invalidArchive }
        let route: NativeAIRoute
        switch self.route {
        case "off": route = .off
        case "on-device": route = .onDevice
        default:
            guard let provider = NativeAIProvider(rawValue: self.route) else {
                throw LedgerPersistenceError.invalidArchive
            }
            route = .cloud(provider)
        }
        var models: [NativeAIProvider: String] = [:]
        for (key, model) in self.models {
            guard let provider = NativeAIProvider(rawValue: key) else { throw LedgerPersistenceError.invalidArchive }
            models[provider] = model
        }
        let credentials = Dictionary(
            credentials.map {
                (
                    $0.provider,
                    NativeAICredentialStatus(
                        handle: $0.handle, suffix: $0.suffix, origin: $0.origin, validatedAt: $0.validatedAt)
                )
            }
        ) { first, _ in first }
        let reviews = try self.reviews.map {
            guard let cadence = NativeAIReviewCadence(rawValue: $0.cadence) else {
                throw LedgerPersistenceError.invalidArchive
            }
            return try NativeAIReviewPolicy(
                id: $0.id, spaceID: .init($0.space), name: $0.name, cadence: cadence, paused: $0.paused)
        }
        let limit = try monthlyLimitUSD.map {
            guard let value = NativeAILimit.parse($0) else {
                throw LedgerPersistenceError.invalidArchive
            }
            return value
        }
        return .init(
            route: route, models: models, reviewsBeforeSending: reviewsBeforeSending, credentials: credentials,
            reviews: reviews, monthlyLimitUSD: limit, revision: .init(revision))
    }
}

struct AIWireUsageTotal: Codable {
    let requests: Int
    let inputTokens: Int
    let outputTokens: Int
    let chargeUSD: String
    let unpricedRequests: Int
    let heldUSD: String
    let unknownRequests: Int
    let approximateUnknownUSD: String

    init(_ value: NativeAIUsageTotal) {
        requests = value.requests; inputTokens = value.inputTokens; outputTokens = value.outputTokens
        chargeUSD = NSDecimalNumber(decimal: value.chargeUSD).description(withLocale: Locale(identifier: "en_US_POSIX"))
        unpricedRequests = value.unpricedRequests
        heldUSD = NSDecimalNumber(decimal: value.heldUSD).description(withLocale: Locale(identifier: "en_US_POSIX"))
        unknownRequests = value.unknownRequests
        approximateUnknownUSD = NSDecimalNumber(decimal: value.approximateUnknownUSD).description(
            withLocale: Locale(identifier: "en_US_POSIX"))
    }

    private static func amount(_ text: String) -> Decimal? {
        let parts = text.split(separator: ".", omittingEmptySubsequences: false)
        guard (1...2).contains(parts.count), parts.allSatisfy({ !$0.isEmpty && $0.allSatisfy(\.isASCII) }),
            parts.allSatisfy({ $0.allSatisfy(\.isNumber) }),
            let value = Decimal(string: text, locale: Locale(identifier: "en_US_POSIX"))
        else { return nil }
        return value
    }

    func value() throws -> NativeAIUsageTotal {
        guard let charge = Self.amount(chargeUSD), let held = Self.amount(heldUSD),
            let approximate = Self.amount(approximateUnknownUSD), requests >= 0, inputTokens >= 0,
            outputTokens >= 0, unpricedRequests >= 0, unknownRequests >= 0
        else { throw LedgerPersistenceError.invalidArchive }
        var total = NativeAIUsageTotal()
        total.requests = requests; total.inputTokens = inputTokens; total.outputTokens = outputTokens
        total.chargeUSD = charge; total.unpricedRequests = unpricedRequests; total.heldUSD = held
        total.unknownRequests = unknownRequests; total.approximateUnknownUSD = approximate
        return total
    }
}
