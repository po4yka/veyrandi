public import Foundation
public import Observation
public import VeyrandiCore

@MainActor
@Observable
public final class NativeCurrencySession {
    public private(set) var value: NativeCurrencyPreferences?
    public private(set) var isLoading = false
    public private(set) var isSaving = false
    public private(set) var failed = false
    public private(set) var feedFailed = false
    private let store: any NativeCurrencyStore
    private let feeds: (any NativeRateFeedReader)?
    private let clock: @Sendable () -> Date
    private var lastRequest: Date?

    public init(
        store: any NativeCurrencyStore, feeds: (any NativeRateFeedReader)? = nil, now: @escaping @Sendable () -> Date
    ) {
        self.store = store; self.feeds = feeds; self.clock = now
    }
    public func now() -> Date { clock() }
    public var hasLoaded: Bool { value != nil }
    public func load() async {
        guard !isLoading, !isSaving else { return }
        isLoading = true
        defer { isLoading = false }
        do { value = try await store.read(); failed = false } catch { failed = true }
    }
    @discardableResult
    public func chooseReportingCurrency(_ currency: Currency) async -> Bool {
        guard let current = value, !isLoading, !isSaving else { return false }
        isSaving = true
        defer { isSaving = false }
        do {
            value = try await store.chooseReportingCurrency(currency, expectedRevision: current.revision)
            failed = false
            return true
        } catch { failed = true; return false }
    }
    @discardableResult
    public func retainManualRate(_ fact: NativeManualRateFact) async -> Bool {
        guard let current = value, !isLoading, !isSaving else { return false }
        isSaving = true
        defer { isSaving = false }
        do {
            value = try await store.retainManualRate(fact, expectedRevision: current.revision)
            failed = false
            return true
        } catch { failed = true; return false }
    }

    @discardableResult
    public func chooseFeed(_ feed: NativeRateFeed?, today: FinancialDate) async -> Bool {
        guard let current = value, !isLoading, !isSaving else { return false }
        guard feed != current.feed else { return true }
        isSaving = true
        do {
            value = try await store.saveFeed(
                feed.map { try NativeRateFeedState(feed: $0) }, expectedRevision: current.revision)
            failed = false; feedFailed = false
        } catch {
            isSaving = false; failed = true; return false
        }
        isSaving = false
        guard feed != nil else { return true }
        return await refreshFeed(today: today)
    }

    @discardableResult
    public func refreshFeed(today: FinancialDate) async -> Bool {
        guard let current = value, let state = current.feedState, let feeds, !isLoading, !isSaving else {
            return false
        }
        isSaving = true
        defer { isSaving = false }
        lastRequest = now()
        let read: [ExchangeRateBasis]
        do {
            read = try await feeds.latest(state.feed, asOf: today)
        } catch {
            feedFailed = true
            do {
                let checked = try state.checked(at: now())
                value = try await store.saveFeed(checked, expectedRevision: current.revision)
            } catch {
                failed = true
            }
            return false
        }
        do {
            value = try await store.saveFeed(
                try state.adding(read, at: now()), expectedRevision: current.revision)
            feedFailed = false; failed = false
            return true
        } catch {
            failed = true; feedFailed = false
            return false
        }
    }

    public func refreshIfOld(
        today: FinancialDate, calendar: Calendar = Calendar(identifier: .gregorian)
    ) async {
        guard let state = value?.feedState else { return }
        if let last = lastRequest ?? state.checkedAt {
            let parts = calendar.dateComponents([.year, .month, .day], from: last)
            if parts.year == today.year, parts.month == today.month, parts.day == today.day { return }
        }
        await refreshFeed(today: today)
    }
}
