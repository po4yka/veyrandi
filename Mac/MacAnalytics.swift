import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacAnalyticsSelection {
    var range = NativeAnalyticsRange.month
    var anchor: FinancialDate?
    var filter = NativeAnalyticsFilter()
    var imported = true
    var page = Page.periods

    enum Page: CaseIterable {
        case periods, categories, accounts, weeks, places

        var title: LocalizedStringKey {
            switch self {
            case .periods: "Cash flow"
            case .categories: "Categories"
            case .accounts: "Accounts"
            case .weeks: "Week over week"
            case .places: "Places"
            }
        }
    }
}

struct MacAnalytics: View {
    @Environment(\.locale) private var locale
    let ledger: MacLedger
    let request: MacReport.Request
    let read: FinancialEngineRead
    @Binding var selection: MacAnalyticsSelection
    let showRecords: ([EntityID<LedgerEvent>]) -> Void
    @Environment(\.amountsHidden) private var hidden
    @State private var loaded: Report?
    @State private var failed: Query?
    @State private var attempt = 0
    @State private var asking = false

    private struct Query: Equatable, Sendable {
        let request: MacReport.Request
        let range: NativeAnalyticsRange
        let anchor: FinancialDate?
        let filter: NativeAnalyticsFilter
        let imported: Bool
        let attempt: Int
    }

    private struct Report: Sendable {
        let query: Query
        let result: NativeAnalyticsResult
        let bounds: NativeAnalyticsBounds

        @concurrent static func load(_ query: Query, in read: FinancialEngineRead) async throws -> Self {
            let request = query.request
            guard request.basis == read.basis else { throw DomainValidationError.conflict }
            let scope = try NativeAnalyticsScope(
                range: query.range, containing: query.anchor ?? request.today,
                firstWeekday: request.weekday)
            let input = NativeAnalyticsInput(
                read: read, scope: scope, today: request.today, reportingCurrency: request.currency,
                rates: request.preferences.activeRates, filter: query.filter, includesImported: query.imported)
            return try Self(
                query: query, result: .init(input: input, instant: Date()),
                bounds: NativeAnalyticsBounds(read: read, today: request.today))
        }
    }

    var body: some View {
        let query = Query(
            request: request, range: selection.range, anchor: selection.anchor,
            filter: selection.filter, imported: selection.imported, attempt: attempt)
        VStack(alignment: .leading, spacing: 12) {
            header
            if let loaded, loaded.query == query {
                controls(loaded)
                ScrollView {
                    VStack(alignment: .leading, spacing: Lumen.cardGap) {
                        MacAnalyticsLead(
                            report: loaded.result.report, currency: request.currency,
                            showCategories: { selection.page = .categories }, showRecords: showRecords)
                        if !hidden {
                            MacAnalyticsBreakdown(
                                ledger: ledger,
                                result: loaded.result, selection: $selection.page, showRecords: showRecords)
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }
            } else if failed == query {
                ContentUnavailableView {
                    Label("Report unavailable", systemImage: "exclamationmark.triangle")
                } actions: {
                    Button("Retry") { attempt += 1 }
                }
            } else {
                ProgressView("Calculating report").frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .padding().navigationTitle(String(localized: LocalizedStringResource("Analytics", locale: locale)))
        .sheet(isPresented: $asking) {
            MacAskAI(ledger: ledger, request: request)
        }
        .task(id: query) {
            do {
                let value = try await Report.load(query, in: read)
                try Task.checkCancellation()
                failed = nil
                loaded = value
            } catch {
                if !Task.isCancelled { failed = query }
            }
        }
    }

    private var header: some View {
        HStack {
            Picker("Period", selection: $selection.range) {
                Text("Week").tag(NativeAnalyticsRange.week)
                Text("Month").tag(NativeAnalyticsRange.month)
                Text("Year").tag(NativeAnalyticsRange.year)
            }.pickerStyle(.segmented).labelsHidden().fixedSize().accessibilityIdentifier("analyticsRange")
            Spacer()
            Button("Ask AI") { asking = true }
                .disabled(hidden || ledger.bookReadFailed)
                .accessibilityIdentifier("askAI")
            Picker(
                "Reporting currency",
                selection: Binding(
                    get: { request.currency.code },
                    set: { code in
                        if let next = Currency(isoCode: code) { Task { await ledger.chooseCurrency(next) } }
                    })
            ) {
                ForEach(Currency.supportedCodes, id: \.self) { Text(verbatim: $0).tag($0) }
            }.labelsHidden().fixedSize()
        }
    }

    private func controls(_ report: Report) -> some View {
        let scope = report.result.input.scope
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Button("Previous period", systemImage: "chevron.backward") { move(scope, by: -1) }
                    .labelStyle(.iconOnly).disabled(!report.bounds.canStepBack(from: scope))
                MacPeriodText(period: report.result.report.covered)
                Button("Next period", systemImage: "chevron.forward") { move(scope, by: 1) }
                    .labelStyle(.iconOnly).disabled(!report.bounds.canStepForward(from: scope))
                Button("Today") { selection.anchor = nil }.disabled(selection.anchor == nil)
                Spacer()
                if report.result.holdsImportedHistory {
                    Toggle("Include imported history", isOn: $selection.imported)
                }
            }.buttonStyle(.borderless)
            if !hidden { filters }
        }
    }

    private func move(_ scope: NativeAnalyticsScope, by delta: Int) {
        do { selection.anchor = try scope.stepped(by: delta).period.start } catch {
            failed = loaded?.query; loaded = nil
        }
    }

    private var filters: some View {
        HStack {
            Picker("Account", selection: $selection.filter.account) {
                Text("All accounts").tag(EntityID<Account>?.none)
                ForEach(read.ledger.accounts, id: \.id) { item in Text(verbatim: item.name).tag(Optional(item.id)) }
            }
            Picker("Category", selection: $selection.filter.category) {
                Text("All categories").tag(EntityID<VeyrandiCore.Category>?.none)
                ForEach(read.ledger.catalog.categories, id: \.id) { item in
                    Text(verbatim: item.name).tag(Optional(item.id))
                }
            }
            Button("Clear filters") { selection.filter = .init() }.disabled(selection.filter.isEmpty)
        }.labelsHidden()
    }
}

struct MacPeriodText: View {
    let period: FinancialDateRange

    var body: some View {
        HStack(spacing: 4) {
            MacFinancialDateText(day: period.start)
            if period.end != period.start {
                Text(verbatim: "–")
                MacFinancialDateText(day: period.end)
            }
        }.accessibilityElement(children: .combine)
    }
}
