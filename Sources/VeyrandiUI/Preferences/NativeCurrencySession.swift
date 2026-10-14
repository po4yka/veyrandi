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
    private let store: any NativeCurrencyStore

    public init(store: any NativeCurrencyStore) { self.store = store }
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
}
