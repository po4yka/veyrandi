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
    private static var connectingHandles: Set<UUID> = []
    private let store: any NativeAIPreferencesStore
    private let service: any NativeAIService
    private let clock: @Sendable () -> Date

    public init(
        store: any NativeAIPreferencesStore, service: any NativeAIService,
        now: @escaping @Sendable () -> Date
    ) {
        self.store = store; self.service = service; self.clock = now
    }

    func now() -> Date { clock() }

    public func load() async {
        do {
            preferences = try await store.read()
            for provider in NativeAIProvider.allCases {
                let handle = preferences.credentials[provider]?.handle
                let catalog = try await store.catalog(for: provider, matching: handle)
                if preferences.credentials[provider]?.handle == handle { catalogs[provider] = catalog }
                try await removeOrphanedKeys(provider)
            }
            storeUnavailable = false
        } catch { storeUnavailable = true }
    }

    public func blocker(_ provider: NativeAIProvider, model requestedModel: String? = nil) -> NativeAIFailure? {
        guard let handle = preferences.credentials[provider]?.handle else { return .missingKey }
        guard let model = requestedModel ?? preferences.models[provider] else { return .modelUnavailable }
        guard let catalog = catalogs[provider], catalog.credentialHandle == handle,
            catalog.models.contains(where: { $0.id == model })
        else {
            return .modelUnavailable
        }
        return catalog.canEnforceLimit(preferences.monthlyLimitUSD, for: model) ? nil : .limitUnchecked
    }

    @discardableResult
    public func use(_ route: NativeAIRoute) async -> Bool {
        await update(if: { _ in route.provider.flatMap { self.blocker($0) } == nil }, { $0.route = route })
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

    @discardableResult
    public func chooseModel(_ id: String, for provider: NativeAIProvider) async -> Bool {
        guard let handle = preferences.credentials[provider]?.handle else { return false }
        return await update(
            if: { $0.credentials[provider]?.handle == handle && self.blocker(provider, model: id) == nil },
            { $0.models[provider] = id })
    }

    public func refreshCatalog(_ provider: NativeAIProvider) async {
        await run(provider) { try await self.loadCatalog(provider) }
    }

    public func refreshUsage(_ provider: NativeAIProvider) async {
        do {
            totals[provider] = try await store.usageTotal(for: provider, month: NativeAIUsageMonth(now()))
        } catch {
            totals[provider] = nil
        }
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
            let previous = self.preferences.credentials[.openRouter]?.handle
            let handle = UUID()
            Self.connectingHandles.insert(handle)
            defer { Self.connectingHandles.remove(handle) }
            let facts = try await self.service.exchangeOpenRouterCode(code, verifier: pending.verifier, handle: handle)
            try await self.accept(facts, provider: .openRouter, origin: .signIn, handle: handle, previous: previous)
        }
    }

    public func cancelOpenRouterSignIn() { pendingSignIn = nil }
}

extension NativeAISettingsSession {
    private func accept(
        _ facts: NativeAIAccountFacts, provider: NativeAIProvider, origin: NativeAIKeyOrigin, handle: UUID,
        previous: UUID?
    ) async throws {
        let status = NativeAICredentialStatus(handle: handle, suffix: facts.suffix, origin: origin, validatedAt: now())
        var previousModel: String?
        guard
            await update(
                if: { $0.credentials[provider]?.handle == previous },
                {
                    previousModel = $0.models.removeValue(forKey: provider)
                    $0.credentials[provider] = status
                })
        else {
            try await service.removeKey(provider, handle: handle)
            throw storeUnavailable ? NativeAIFailure.keyStoreUnavailable : .routeChanged
        }
        accounts[provider] = facts
        if let previous { await removeOrphanedKey(provider, handle: previous) }
        catalogs[provider] = nil
        do {
            try await loadCatalog(provider, verified: facts.verifiedCatalog)
        } catch {
            failure = error as? NativeAIFailure ?? .serverError
            return
        }
        guard let catalog = catalogs[provider], catalog.credentialHandle == handle,
            let model = previousModel ?? catalog.defaultModel, catalog.models.contains(where: { $0.id == model })
        else { return }
        await update(
            if: {
                $0.credentials[provider]?.handle == handle && $0.models[provider] == nil
                    && self.blocker(provider, model: model) == nil
            },
            { $0.models[provider] = model })
    }

    private func loadCatalog(_ provider: NativeAIProvider, verified: NativeAIModelCatalog? = nil) async throws {
        guard let handle = preferences.credentials[provider]?.handle else { throw NativeAIFailure.missingKey }
        let catalog: NativeAIModelCatalog
        if let verified {
            guard verified.credentialHandle == handle, verified.provider == provider else {
                throw NativeAIFailure.routeChanged
            }
            catalog = verified
        } else {
            catalog = try await service.catalog(provider, handle: handle, at: now())
        }
        let accepted = try await store.saveCatalog(catalog)
        guard preferences.credentials[provider]?.handle == handle else { throw NativeAIFailure.routeChanged }
        catalogs[provider] = accepted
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
    private func update(
        if predicate: (NativeAIPreferences) -> Bool = { _ in true }, _ change: (inout NativeAIPreferences) -> Void
    ) async -> Bool {
        for _ in 0..<2 {
            var value = preferences
            guard predicate(value) else { return false }
            change(&value)
            do {
                preferences = try await store.save(value, expectedRevision: preferences.revision)
                storeUnavailable = false
                return true
            } catch {
                do {
                    preferences = try await store.read()
                } catch {
                    break
                }
                storeUnavailable = false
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
        let previous = preferences.credentials[.chatGPTPlan]?.handle
        self.catalogs[.chatGPTPlan] = nil
        guard
            await self.update(
                if: { $0.credentials[.chatGPTPlan]?.handle == previous },
                { value in
                    value.models[.chatGPTPlan] = nil
                    value.credentials[.chatGPTPlan] =
                        account.permitsUsage
                        ? .init(handle: account.handle, suffix: "", origin: .signIn, validatedAt: self.now()) : nil
                    if value.route == .cloud(.chatGPTPlan) { value.route = .off }
                })
        else { throw storeUnavailable ? NativeAIFailure.keyStoreUnavailable : .routeChanged }
    }

    public func disconnectPlan() async {
        guard let connection = service as? any ChatGPTPlanConnecting else { return }
        await run(.chatGPTPlan) {
            let previous = self.preferences.credentials[.chatGPTPlan]?.handle
            self.remoteRevocationUnconfirmed = try await !connection.disconnect()
            self.planAccount = nil
            self.catalogs[.chatGPTPlan] = nil
            guard
                await self.update(
                    if: { $0.credentials[.chatGPTPlan]?.handle == previous },
                    { value in
                        value.credentials[.chatGPTPlan] = nil
                        value.models[.chatGPTPlan] = nil
                        if value.route == .cloud(.chatGPTPlan) { value.route = .off }
                    })
            else { throw self.storeUnavailable ? NativeAIFailure.keyStoreUnavailable : .routeChanged }
        }
    }
}

extension NativeAISettingsSession {
    @discardableResult
    public func connect(key: String, provider: NativeAIProvider) async -> Bool {
        await run(provider) {
            let previous = self.preferences.credentials[provider]?.handle
            let handle = UUID()
            Self.connectingHandles.insert(handle)
            defer { Self.connectingHandles.remove(handle) }
            let facts = try await self.service.connect(key: key, provider: provider, handle: handle)
            try await self.accept(facts, provider: provider, origin: .pasted, handle: handle, previous: previous)
        }
    }

    public func removeKey(_ provider: NativeAIProvider) async {
        await run(provider) {
            guard let handle = self.preferences.credentials[provider]?.handle else { return }
            let saved = await self.update(
                if: { $0.credentials[provider]?.handle == handle },
                {
                    $0.credentials[provider] = nil
                    if $0.route == .cloud(provider) { $0.route = .off }
                })
            guard saved else { throw self.storeUnavailable ? NativeAIFailure.keyStoreUnavailable : .routeChanged }
            self.catalogs[provider] = nil
            self.accounts[provider] = nil
            try await self.service.removeKey(provider, handle: handle)
        }
    }
}

extension NativeAISettingsSession {
    public func failOpenRouterSignIn() {
        pendingSignIn = nil
        failure = .signInFailed
    }

    private func removeOrphanedKey(_ provider: NativeAIProvider, handle: UUID) async {
        await service.removeKeyOrKeepOrphan(provider, handle: handle)
    }

    private func removeOrphanedKeys(_ provider: NativeAIProvider) async throws {
        guard let stored = await service.storedHandlesIfReadable(provider) else { return }
        let candidates = stored.subtracting(Self.connectingHandles)
        if !candidates.isEmpty {
            let active = try await store.read().credentials[provider]?.handle
            for handle in candidates where handle != active {
                await removeOrphanedKey(provider, handle: handle)
            }
        }
    }
}
