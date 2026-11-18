public import Foundation
public import Observation
public import VeyrandiApplication
public import VeyrandiCore

@MainActor
@Observable
public final class NativeCurrencySession {
    public private(set) var value: NativeCurrencyPreferences?
    public private(set) var isLoading = false
    public private(set) var isSaving = false
    public private(set) var failed = false
    /// The last feed read failed; the retained rates stay in use.
    public private(set) var feedFailed = false
    private let store: any NativeCurrencyStore
    private let feeds: (any NativeRateFeedReader)?

    public init(store: any NativeCurrencyStore, feeds: (any NativeRateFeedReader)? = nil) {
        self.store = store; self.feeds = feeds
    }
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

    /// Turns a feed on after the person accepted its disclosure, then reads it; nil turns the feed off. Another
    /// feed drops the rates of the previous one.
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

    /// Reads the feed that is on and keeps its new rates. Nothing is sent while no feed is on.
    @discardableResult
    public func refreshFeed(today: FinancialDate) async -> Bool {
        guard let current = value, let state = current.feedState, let feeds, !isLoading, !isSaving else {
            return false
        }
        isSaving = true
        defer { isSaving = false }
        let read: [ExchangeRateBasis]
        do {
            read = try await feeds.latest(state.feed, asOf: today)
        } catch {
            feedFailed = true
            // A failed read also counts for the once-a-day limit.
            if let checked = try? state.checked(at: Date()),
                let saved = try? await store.saveFeed(checked, expectedRevision: current.revision)
            {
                value = saved
            }
            return false
        }
        do {
            value = try await store.saveFeed(
                try state.adding(read, at: Date()), expectedRevision: current.revision)
            feedFailed = false; failed = false
            return true
        } catch {
            // The bank answered; the rates were not saved. That is a save failure, not an unreachable bank.
            failed = true; feedFailed = false
            return false
        }
    }

    /// Reads the feed when it is on and its last read was not today.
    public func refreshIfOld(today: FinancialDate, calendar: Calendar = .current) async {
        guard let state = value?.feedState else { return }
        if let updated = state.checkedAt {
            let parts = calendar.dateComponents([.year, .month, .day], from: updated)
            if parts.year == today.year, parts.month == today.month, parts.day == today.day { return }
        }
        await refreshFeed(today: today)
    }
}
