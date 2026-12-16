import Foundation
import SwiftUI
import VeyrandiApplication
import VeyrandiCore

extension MacPlanRow {
    func matches(_ source: NativePlannedItem.Source) -> Bool {
        switch (source, item) {
        case (.payment(let plan, let slot), .payment(let entry)): entry.plan == plan && entry.slot == slot
        case (.subscription(let id), .subscription(let plan)): plan.subscription.id == id
        default: false
        }
    }
}

struct MacCalendarButton: View {
    let request: MacReport.Request
    let read: FinancialEngineRead
    let planning: Bool
    @Binding var key: Int
    let ready: Bool
    let openRecords: MacShowRecords
    let openPlan: (NativePlannedItem.Source) -> Void
    @State private var presented = false

    var body: some View {
        Button("Calendar", systemImage: "calendar") { presented = true }
            .accessibilityIdentifier("openMonthCalendar")
            .sheet(isPresented: $presented) {
                MacMonthBrowser(
                    request: request, read: read, planning: planning, key: $key,
                    openRecords: openRecords, openPlan: openPlan, ready: ready
                )
                .modifier(MacSheetPrivacy())
            }
    }
}

private struct MacMonthBrowser: View {
    let request: MacReport.Request
    let read: FinancialEngineRead
    let planning: Bool
    @Binding var key: Int
    let openRecords: MacShowRecords
    let openPlan: (NativePlannedItem.Source) -> Void
    let ready: Bool
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @State private var detail = false
    @State private var selected: FinancialDate?
    @State private var result: Result?
    @State private var failed: Query?

    private struct Query: Equatable, Sendable {
        let request: MacReport.Request
        let planning: Bool
        let weekday: Int
    }

    private struct Result: Sendable {
        let query: Query
        let content: Content
    }

    private enum Content: Sendable {
        case recorded(NativeCalendarMonth, NativeMonthStory?)
        case planned(NativePlannedMonth, NativePlannedDay, NativeSubscriptionMonthCost, NativeSubscriptionPlan)
    }

    private var query: Query {
        Query(request: request, planning: planning, weekday: locale.calendar.firstWeekday)
    }

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                MacMonthPicker(month: request.month, key: $key, day: $selected)
                    .disabled(planning && detail)
                Spacer()
                Picker("View", selection: $detail) {
                    Text("Calendar").tag(false)
                    if planning {
                        Text("Subscription forecast").tag(true)
                    } else {
                        Text("Month story").tag(true)
                    }
                }.pickerStyle(.segmented).labelsHidden().fixedSize()
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.cancelAction)
            }
            if let result, result.query == query {
                content(result.content).disabled(planning && !ready)
            } else if failed == query {
                ContentUnavailableView("Report unavailable", systemImage: "calendar.badge.exclamationmark")
                Button("Retry") { Task { await load() } }
            } else {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .padding().frame(minWidth: 855, idealWidth: 980, minHeight: 510, idealHeight: 640)
        .task(id: query) { await load() }
    }

    @ViewBuilder private func content(_ value: Content) -> some View {
        switch value {
        case .recorded(let month, let story):
            if detail {
                MacMonthStory(
                    story: story, currency: request.currency, period: request.month.periodIfAvailable, open: records)
            } else {
                MacCalendarGrid(
                    month: .recorded(month), request: request, selected: $selected,
                    openRecords: records, openPlan: plan)
            }
        case .planned(let month, let total, let cost, let forecast):
            if detail {
                MacSubscriptionForecast(plan: forecast, open: plan)
            } else {
                MacCalendarGrid(
                    month: .planned(month, total, cost), request: request, selected: $selected,
                    openRecords: records, openPlan: plan)
            }
        }
    }

    private var records: MacShowRecords {
        .init { ids, scope in
            dismiss()
            openRecords.open(ids, scope)
        }
    }

    private func plan(_ source: NativePlannedItem.Source) {
        dismiss()
        openPlan(source)
    }

    private func load() async {
        let input = query
        failed = nil
        do {
            let content = try await Self.build(input, read: read)
            guard !Task.isCancelled else { return }
            result = Result(query: input, content: content)
        } catch {
            if !Task.isCancelled { failed = input }
        }
    }

    @concurrent private static func build(_ query: Query, read: FinancialEngineRead) async throws -> Content {
        let request = query.request
        let month = request.month
        let today = request.today
        let currency = request.currency
        guard request.basis == read.basis else { throw DomainValidationError.conflict }
        if query.planning {
            let book = read.ledger
            let items = try NativePlannedCalendar.items(in: book, window: month.period, asOf: today)
            let plans = book.planning.subscriptions
            return try .planned(
                NativePlannedCalendar.month(month, items: items, firstWeekday: query.weekday),
                NativePlannedDay(date: month.first, items: items),
                NativeSubscriptionMonthCost.make(plans: plans, month: month, reportingCurrency: currency),
                NativeSubscriptionPlan.make(plans: plans, today: today, reportingCurrency: currency))
        }
        let rates = request.preferences.activeRates
        guard
            let full = NativeFinancialReport.calculateIfAvailable(
                read: read, period: try month.period, cutoff: today, reportingCurrency: currency, rates: rates)
        else { throw DomainValidationError.conflict }
        let calendar = try NativeCalendarCalculation.make(
            report: full, month: month, today: today, firstWeekday: query.weekday)
        let story = month.coveredPeriodIfAvailable(today: today).flatMap { period in
            NativeFinancialReport.calculateIfAvailable(
                read: read, period: period, cutoff: today, reportingCurrency: currency, rates: rates)
        }.flatMap { NativeMonthStoryCalculation.makeIfAvailable(report: $0, today: today) }
        return .recorded(calendar, story)
    }
}
