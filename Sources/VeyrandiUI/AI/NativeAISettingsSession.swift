public import Foundation
public import Observation
public import VeyrandiApplication

@MainActor @Observable
public final class NativeAISettingsSession {
    public private(set) var preferences = NativeAIPreferences()
    public private(set) var catalogs: [NativeAIProvider: NativeAIModelCatalog] = [:]
    public private(set) var accounts: [NativeAIProvider: NativeAIAccountFacts] = [:]
    public private(set) var totals: [NativeAIProvider: NativeAIUsageTotal] = [:]
    public private(set) var planAccount: ChatGPTPlanAccount?
    public private(set) var remoteRevocationUnconfirmed = false
    public private(set) var busy: NativeAIProvider?
    public private(set) var failure: NativeAIFailure?
    public private(set) var storeUnavailable = false
    @ObservationIgnored private var pendingSignIn: NativeOpenRouterSignIn?
    private let store: any NativeAIPreferencesStore
    private let service: any NativeAIService
    private let now: @Sendable () -> Date

    public init(
        store: any NativeAIPreferencesStore, service: any NativeAIService,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.store = store; self.service = service; self.now = now
    }

    public func load() async {
        do {
            preferences = try await store.read()
            for provider in NativeAIProvider.allCases {
                catalogs[provider] = try await store.catalog(for: provider)
            }
            storeUnavailable = false
        } catch { storeUnavailable = true }
    }

    public func blocker(_ provider: NativeAIProvider) -> NativeAIFailure? {
        if preferences.credentials[provider] == nil { return .missingKey }
        guard let model = preferences.models[provider] else { return .modelUnavailable }
        if let catalog = catalogs[provider], !catalog.models.contains(where: { $0.id == model }) {
            return .modelUnavailable
        }
        return nil
    }

    @discardableResult
    public func use(_ route: NativeAIRoute) async -> Bool {
        if let provider = route.provider, blocker(provider) != nil { return false }
        return await update { $0.route = route }
    }

    @discardableResult
    public func setMonthlyLimit(_ value: Decimal?) async -> Bool {
        if let value, value.isNaN || value <= 0 { return false }
        return await update { $0.monthlyLimitUSD = value }
    }

    public var monthSpentUSD: Decimal { totals.values.reduce(0) { $0 + $1.chargeUSD + $1.heldUSD } }

    public func refreshAllUsage() async {
        for provider in NativeAIProvider.allCases { await refreshUsage(provider) }
    }

    @discardableResult
    public func saveReview(_ review: NativeAIReviewPolicy) async -> Bool {
        await update { value in
            if let index = value.reviews.firstIndex(where: { $0.id == review.id }) {
                value.reviews[index] = review
            } else {
                value.reviews.append(review)
            }
        }
    }

    @discardableResult
    public func deleteReview(_ id: UUID) async -> Bool {
        await update { $0.reviews.removeAll { $0.id == id } }
    }

    public func setReviewsBeforeSending(_ value: Bool) async {
        await update { $0.reviewsBeforeSending = value }
    }

    public func chooseModel(_ id: String, for provider: NativeAIProvider) async {
        guard catalogs[provider]?.models.contains(where: { $0.id == id }) == true else { return }
        await update { $0.models[provider] = id }
    }

    @discardableResult
    public func connect(key: String, provider: NativeAIProvider) async -> Bool {
        await run(provider) {
            let handle = UUID()
            let facts = try await self.service.connect(key: key, provider: provider, handle: handle)
            try await self.accept(facts, provider: provider, origin: .pasted, handle: handle)
        }
    }

    public func removeKey(_ provider: NativeAIProvider) async {
        await run(provider) {
            try await self.service.removeKey(provider)
            self.accounts[provider] = nil
            let saved = await self.update {
                $0.credentials[provider] = nil
                if $0.route == .cloud(provider) { $0.route = .off }
            }
            if !saved { throw NativeAIFailure.keyStoreUnavailable }
        }
    }

    public func refreshCatalog(_ provider: NativeAIProvider) async {
        await run(provider) { try await self.loadCatalog(provider) }
    }

    public func refreshUsage(_ provider: NativeAIProvider) async {
        totals[provider] = try? await store.usageTotal(for: provider, month: NativeAIUsageMonth(now()))
    }

    public func refreshAccount(_ provider: NativeAIProvider) async {
        guard preferences.credentials[provider] != nil else { return }
        await run(provider) { self.accounts[provider] = try await self.service.account(provider) }
    }

    public func beginOpenRouterSignIn() -> URL {
        let signIn = NativeOpenRouterSignIn()
        pendingSignIn = signIn
        return signIn.authorizationURL
    }

    @discardableResult
    public func finishOpenRouterSignIn(callback: URL?) async -> Bool {
        let pending = pendingSignIn
        pendingSignIn = nil
        guard let pending, let callback, let code = pending.code(from: callback) else {
            failure = .signInFailed
            return false
        }
        return await run(.openRouter) {
            let handle = UUID()
            let facts = try await self.service.exchangeOpenRouterCode(code, verifier: pending.verifier, handle: handle)
            try await self.accept(facts, provider: .openRouter, origin: .signIn, handle: handle)
        }
    }

    public func cancelOpenRouterSignIn() { pendingSignIn = nil }

    private func accept(
        _ facts: NativeAIAccountFacts, provider: NativeAIProvider, origin: NativeAIKeyOrigin, handle: UUID
    ) async throws {
        accounts[provider] = facts
        let status = NativeAICredentialStatus(handle: handle, suffix: facts.suffix, origin: origin, validatedAt: now())
        guard await update({ $0.credentials[provider] = status }) else {
            try? await service.removeKey(provider)
            accounts[provider] = nil
            throw NativeAIFailure.keyStoreUnavailable
        }
        if preferences.models[provider] == nil {
            try? await loadCatalog(provider)
            if let model = catalogs[provider]?.defaultModel { await update { $0.models[provider] = model } }
        }
    }

    private func loadCatalog(_ provider: NativeAIProvider) async throws {
        let catalog = try await service.catalog(provider, at: now())
        try await store.saveCatalog(catalog)
        catalogs[provider] = catalog
    }

    @discardableResult
    private func run(_ provider: NativeAIProvider, _ work: () async throws -> Void) async -> Bool {
        guard busy == nil else { return false }
        busy = provider; failure = nil
        defer { busy = nil }
        do {
            try await work()
            return true
        } catch {
            failure = error as? NativeAIFailure ?? .serverError
            return false
        }
    }

    @discardableResult
    private func update(_ change: (inout NativeAIPreferences) -> Void) async -> Bool {
        for _ in 0..<2 {
            var value = preferences
            change(&value)
            do {
                preferences = try await store.save(value, expectedRevision: preferences.revision)
                storeUnavailable = false
                return true
            } catch {
                guard let current = try? await store.read() else { break }
                preferences = current
            }
        }
        storeUnavailable = true
        return false
    }
}

extension NativeAISettingsSession {
    public func loadPlanAccount() async {
        guard let connection = service as? any ChatGPTPlanConnecting else { return }
        do { planAccount = try await connection.account() } catch { failure = .keyStoreUnavailable }
    }

    public func openPlanSettings() async {
        await loadPlanAccount()
        guard let account = planAccount, account.permitsUsage,
            preferences.credentials[.chatGPTPlan]?.handle != account.handle
        else { return }
        await run(.chatGPTPlan) { try await self.bindPlanAccount(account) }
    }

    public func connectPlan(switchAccount: Bool, open: @escaping @MainActor @Sendable (URL) -> Void) async {
        guard let connection = service as? any ChatGPTPlanConnecting else { failure = .signInFailed; return }
        await run(.chatGPTPlan) {
            let account = try await connection.authorize(switchAccount: switchAccount, open: open)
            self.planAccount = account
            self.remoteRevocationUnconfirmed = false
            try await self.bindPlanAccount(account)
            if account.permitsUsage { try await self.loadCatalog(.chatGPTPlan) }
        }
    }

    private func bindPlanAccount(_ account: ChatGPTPlanAccount) async throws {
        try await store.saveCatalog(.init(provider: .chatGPTPlan, models: [], fetchedAt: .distantPast))
        self.catalogs[.chatGPTPlan] = nil
        guard
            await self.update({ value in
                value.models[.chatGPTPlan] = nil
                value.credentials[.chatGPTPlan] =
                    account.permitsUsage
                    ? .init(handle: account.handle, suffix: "", origin: .signIn, validatedAt: self.now()) : nil
                if value.route == .cloud(.chatGPTPlan) { value.route = .off }
            })
        else { throw NativeAIFailure.keyStoreUnavailable }
    }

    public func disconnectPlan() async {
        guard let connection = service as? any ChatGPTPlanConnecting else { return }
        await run(.chatGPTPlan) {
            self.remoteRevocationUnconfirmed = try await !connection.disconnect()
            self.planAccount = nil
            self.catalogs[.chatGPTPlan] = nil
            guard
                await self.update({ value in
                    value.credentials[.chatGPTPlan] = nil
                    value.models[.chatGPTPlan] = nil
                    if value.route == .cloud(.chatGPTPlan) { value.route = .off }
                })
            else { throw NativeAIFailure.keyStoreUnavailable }
        }
    }

}
