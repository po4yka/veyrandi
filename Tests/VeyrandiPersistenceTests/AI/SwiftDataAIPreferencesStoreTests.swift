import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct SwiftDataAIPreferencesStoreTests {
    private func store() throws -> (SwiftDataAIPreferencesStore, URL) {
        let folder = FileManager.default.temporaryDirectory.appending(path: "veyrandi-ai-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return (SwiftDataAIPreferencesStore(storeURL: folder.appending(path: "ai.sqlite")), folder)
    }

    @Test func unavailableStoreOpensOnDemandAndRetriesAfterRepair() async throws {
        let (store, folder) = try store()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "ai.sqlite")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: false)
        try Data([1]).write(to: url.appending(path: "marker"))
        await #expect(throws: (any Error).self) { try await store.read() }
        try FileManager.default.removeItem(at: url)
        let saved = try await store.save(.init(route: .onDevice), expectedRevision: .initial)
        #expect(try await store.read() == saved)
    }

    @Test func preferencesRoundTripAndKeepNoKey() async throws {
        let (store, folder) = try store()
        defer { try? FileManager.default.removeItem(at: folder) }
        #expect(try await store.read() == NativeAIPreferences())
        let credential = NativeAICredentialStatus(
            suffix: "abcd", origin: .signIn, validatedAt: Date(timeIntervalSince1970: 1_790_000_000))
        let value = NativeAIPreferences(
            route: .cloud(.openRouter), models: [.openRouter: "anthropic/claude-haiku-5-5"],
            reviewsBeforeSending: false, credentials: [.openRouter: credential])
        let saved = try await store.save(value, expectedRevision: .initial)
        #expect(saved.revision == (try Revision.initial.advanced()))
        let read = try await store.read()
        #expect(read == saved)
        #expect(read.cloud?.recipients == ["openrouter", "upstream:anthropic"])
        await #expect(throws: DomainValidationError.conflict) {
            try await store.save(value, expectedRevision: .initial)
        }
    }

    @Test func reviewsAndTheLimitRoundTrip() async throws {
        let (store, folder) = try store()
        defer { try? FileManager.default.removeItem(at: folder) }
        let review = try NativeAIReviewPolicy(spaceID: SpaceID(), name: "Weekly review", cadence: .weekly, paused: true)
        let value = NativeAIPreferences(
            reviews: [review], monthlyLimitUSD: Decimal(string: "2.50", locale: Locale(identifier: "en_US_POSIX")))
        let saved = try await store.save(value, expectedRevision: .initial)
        let read = try await store.read()
        #expect(read == saved)
        #expect(read.reviews == [review])
        #expect(read.monthlyLimitUSD == Decimal(string: "2.50", locale: Locale(identifier: "en_US_POSIX")))
    }

    @Test func aHoldIsAtomicOverEveryProviderAndReleaseReturnsIt() async throws {
        let (store, folder) = try store()
        defer { try? FileManager.default.removeItem(at: folder) }
        let month = NativeAIUsageMonth(Date(timeIntervalSince1970: 1_793_664_000))
        let posix = Locale(identifier: "en_US_POSIX")
        let limit = try #require(Decimal(string: "0.10", locale: posix))
        let estimate = try #require(Decimal(string: "0.04", locale: posix))
        try await store.recordUsage(
            .init(inputTokens: 1, outputTokens: 1, reportedCostUSD: "0.02"), provider: .anthropic, month: month)
        #expect(try await store.hold(estimate, provider: .openAI, month: month, limit: limit))
        #expect(try await store.hold(estimate, provider: .openRouter, month: month, limit: limit))
        #expect(try await !store.hold(estimate, provider: .openAI, month: month, limit: limit))
        #expect(try await store.usageTotal(for: .openAI, month: month)?.heldUSD == estimate)
        try await store.release(estimate, provider: .openAI, month: month)
        #expect(try await store.usageTotal(for: .openAI, month: month)?.heldUSD == 0)
        #expect(try await store.hold(estimate, provider: .openAI, month: month, limit: limit))
    }

    @Test func onlyTheCurrentCredentialCanReadAndReplaceItsCatalog() async throws {
        let (store, folder) = try store()
        defer { try? FileManager.default.removeItem(at: folder) }
        let credential = NativeAICredentialStatus(suffix: "1234", origin: .pasted, validatedAt: Date())
        var saved = try await store.save(.init(credentials: [.anthropic: credential]), expectedRevision: .initial)
        let catalog = NativeAIModelCatalog(
            provider: .anthropic, models: [.init(id: "claude-haiku-5-5", displayName: "Claude Haiku 5.5")],
            fetchedAt: Date(timeIntervalSince1970: 0), credentialHandle: credential.handle)
        #expect(try await store.saveCatalog(catalog) == catalog)
        #expect(try await store.catalog(for: .anthropic, matching: credential.handle) == catalog)
        #expect(try await store.catalog(for: .openAI, matching: credential.handle) == nil)
        #expect(catalog.isStale(at: Date(timeIntervalSince1970: 8 * 24 * 3600)))
        let replacement = NativeAICredentialStatus(suffix: "1234", origin: .pasted, validatedAt: Date())
        saved.credentials[.anthropic] = replacement
        _ = try await store.save(saved, expectedRevision: saved.revision)
        #expect(try await store.catalog(for: .anthropic, matching: credential.handle) == nil)
        let fresh = NativeAIModelCatalog(
            provider: .anthropic, models: [], fetchedAt: Date(), credentialHandle: replacement.handle)
        #expect(try await store.saveCatalog(fresh) == fresh)
        await #expect(throws: DomainValidationError.conflict) { try await store.saveCatalog(catalog) }
        #expect(try await store.catalog(for: .anthropic, matching: replacement.handle) == fresh)
    }

    @Test func anEarlierOrConcurrentCatalogCannotRestoreARemovedModel() async throws {
        let (store, folder) = try store()
        defer { try? FileManager.default.removeItem(at: folder) }
        let reader = SwiftDataAIPreferencesStore(storeURL: folder.appending(path: "ai.sqlite"))
        let key = NativeAICredentialStatus(suffix: "1234", origin: .pasted, validatedAt: Date())
        _ = try await store.save(.init(credentials: [.anthropic: key]), expectedRevision: .initial)
        let newest = NativeAIModelCatalog(
            provider: .anthropic, models: [], fetchedAt: Date(), credentialHandle: key.handle)
        #expect(try await store.saveCatalog(newest) == newest)
        for instant in [newest.fetchedAt.addingTimeInterval(-1), newest.fetchedAt] {
            let late = NativeAIModelCatalog(
                provider: .anthropic, models: [.init(id: "removed", displayName: "Removed")],
                fetchedAt: instant, credentialHandle: key.handle)
            #expect(try await reader.saveCatalog(late) == newest)
            #expect(try await store.catalog(for: .anthropic, matching: key.handle) == newest)
        }
    }

    @Test func usageTotalsAddUpPerProviderAndMonthWithExactCharges() async throws {
        let (store, folder) = try store()
        defer { try? FileManager.default.removeItem(at: folder) }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        let november = NativeAIUsageMonth(Date(timeIntervalSince1970: 1_793_664_000), calendar: calendar)
        let december = NativeAIUsageMonth(Date(timeIntervalSince1970: 1_796_342_400), calendar: calendar)
        #expect(try await store.usageTotal(for: .openRouter, month: november) == nil)
        let usage = NativeAIUsage(inputTokens: 321, outputTokens: 40, reportedCostUSD: "0.000521")
        try await store.recordUsage(usage, provider: .openRouter, month: november)
        try await store.recordUsage(usage, provider: .openRouter, month: november)
        try await store.recordUsage(usage, provider: .openRouter, month: december)
        let total = try #require(try await store.usageTotal(for: .openRouter, month: november))
        #expect(total.requests == 2)
        #expect(total.inputTokens == 642)
        #expect(total.chargeUSD == Decimal(string: "0.001042", locale: Locale(identifier: "en_US_POSIX")))
        #expect(try await store.usageTotal(for: .openRouter, month: december)?.requests == 1)
        #expect(try await store.usageTotal(for: .openAI, month: november) == nil)
    }

    @Test("Values that the store cannot read back are refused and leave the stored state readable")
    func unreadableLimitAndUsageAreRefused() async throws {
        let (store, folder) = try store()
        defer { try? FileManager.default.removeItem(at: folder) }
        await #expect(throws: LedgerPersistenceError.invalidArchive) {
            _ = try await store.save(NativeAIPreferences(monthlyLimitUSD: 0), expectedRevision: .initial)
        }
        #expect(try await store.read() == NativeAIPreferences())
        let month = NativeAIUsageMonth(Date(timeIntervalSince1970: 1_790_000_000))
        await #expect(throws: LedgerPersistenceError.invalidArchive) {
            try await store.recordUnknownCharge(approximateUSD: -1, provider: .openRouter, month: month)
        }
        #expect(try await store.usageTotal(for: .openRouter, month: month) == nil)
        #expect(try await store.hold(1, provider: .openRouter, month: month, limit: 5))
    }
}
