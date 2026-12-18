import Foundation
import Observation
import VeyrandiApplication
import VeyrandiCore

@MainActor @Observable
final class NativeAnalyticsSession {
    private(set) var range = NativeAnalyticsRange.month
    private(set) var anchor: FinancialDate?
    private(set) var filter = NativeAnalyticsFilter()
    private var result: NativeAnalyticsResult?
    private var pendingLead: NativeAnalyticsResult?
    var lead: NativeAnalyticsResult? { result ?? pendingLead }
    private var filtered: NativeAnalyticsReport?
    private var filteredBy: NativeAnalyticsFilter?
    private(set) var failed = false
    var report: NativeAnalyticsReport? { result?.report }
    var input: NativeAnalyticsInput? { result?.input }
    var placesSummary: NativePlacesReport? { result?.places }
    var holdsImportedHistory: Bool { result?.holdsImportedHistory == true }
    @ObservationIgnored private var request: UUID?
    #if os(iOS)
        @ObservationIgnored let places = NativePlacesSession()
    #endif
    @ObservationIgnored let snapshots = NativeOverviewSnapshotSession()

    func selectMonth(starting day: FinancialDate) {
        range = .month
        anchor = day
    }

    func select(anchor: FinancialDate) { self.anchor = anchor }

    func select(period: FinancialDateRange?) { filter.period = period }

    func select(account: EntityID<Account>?) { filter.account = account }

    func select(category: EntityID<VeyrandiCore.Category>?) { filter.category = category }

    func selectedAccountName(in book: LedgerBook?) -> String? {
        filter.account.flatMap { id in book?.accounts.first { $0.id == id }?.name }
    }

    func selectedCategoryName(in book: LedgerBook?) -> String? {
        filter.category.flatMap { id in book?.catalog.categories.first { $0.id == id }?.name }
    }

    var categoriesReport: NativeAnalyticsReport? {
        filter.isEmpty ? report : (filteredBy == filter ? filtered : nil)
    }

    private func previousLead(for next: NativeAnalyticsInput?) -> NativeAnalyticsResult? {
        guard let lead, let next else { return nil }
        let previous = lead.input
        guard previous.read.basis == next.read.basis, previous.today == next.today,
            previous.reportingCurrency == next.reportingCurrency, previous.rates == next.rates,
            previous.filter == next.filter, previous.includesImported == next.includesImported
        else { return nil }
        return lead
    }

    private func begin(_ selection: NativeAnalyticsInput?) -> UUID {
        let id = UUID()
        request = id
        failed = false
        if selection != input {
            pendingLead = previousLead(for: selection)
            result = nil
            snapshots.publish(nil)
        }
        return id
    }

    func reload(
        _ selection: NativeAnalyticsInput?,
        calculate: @Sendable (NativeAnalyticsInput) async throws -> NativeAnalyticsResult
    ) async {
        guard !Task.isCancelled else { return }
        let id = begin(selection)
        defer { if request == id { pendingLead = nil } }
        filtered = nil
        filteredBy = nil
        guard let selection else { return }
        let filter = filter
        do {
            if result == nil {
                let answer = try await calculate(selection)
                guard request == id, !Task.isCancelled else { return }
                guard answer.input == selection else { throw DomainValidationError.conflict }
                result = answer
                snapshots.publish(answer.snapshot)
            }
            guard let result, !filter.isEmpty else { return }
            let narrowed = try await offMainActor { try result.filtered(by: filter) }
            guard request == id, !Task.isCancelled, filter == self.filter else { return }
            filteredBy = filter
            filtered = narrowed
        } catch {
            if request == id, !Task.isCancelled { failed = true }
        }
    }
}

#if os(iOS)
    import SwiftUI

    extension NativeAnalyticsSession {
        var rangeSelection: Binding<NativeAnalyticsRange> {
            Binding(get: { self.range }, set: { self.range = $0 })
        }

        var accountSelection: Binding<EntityID<Account>?> {
            Binding(get: { self.filter.account }, set: { self.select(account: $0) })
        }

        var categorySelection: Binding<EntityID<VeyrandiCore.Category>?> {
            Binding(get: { self.filter.category }, set: { self.select(category: $0) })
        }
    }

    extension EnvironmentValues {
        @Entry var nativeAnalytics: NativeAnalyticsSession?
    }
#endif
