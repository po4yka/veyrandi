import AppKit
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacMenuSummary: View {
    let ledger: MacLedger
    let locked: Bool
    @Environment(\.openWindow) private var openWindow
    @Environment(\.locale) private var locale
    @Environment(\.amountsHidden) private var amountsHidden
    @State private var report: MacReport?
    @State private var failed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !locked {
                summary
            } else {
                Label("Veyrandi", systemImage: "eye.slash")
            }
            Divider()
            Button("Add") {
                MacQuickEntry.shared.openBook = openWindow
                MacQuickEntry.shared.ask()
            }
            .disabled(locked || amountsHidden)
            Button("New Veyrandi Window") {
                NSApp.activate()
                openWindow(id: "book")
            }
        }
        .padding().frame(width: 320)
        .background { MacLight() }
        .onDisappear { report = nil }
        .task { await ledger.open() }
    }

    @ViewBuilder private var summary: some View {
        if ledger.bookReadFailed || ledger.openFailed || ledger.currencyFailed {
            Text("The book may be out of date.")
            Button("Retry") {
                Task {
                    await ledger.open(); await ledger.reload(); await ledger.loadCurrencies()
                }
            }
        } else if let read = ledger.read, let preferences = ledger.currencies {
            if let currency = preferences.reportingCurrency ?? read.ledger.units.first?.currency {
                TimelineView(.everyMinute) { context in
                    if let today = MacFinancialDateText.localDay(context.date) {
                        let request = MacReport.Request(
                            basis: read.basis, month: NativeStoryMonth(containing: today), today: today,
                            weekday: (locale.calendar.firstWeekday + 5) % 7 + 1, currency: currency,
                            preferences: preferences, zone: .current)
                        figures(request, read: read, now: context.date)
                    }
                }
            } else {
                Text("New account")
            }
        } else {
            ProgressView("Opening book")
        }
    }

    private func figures(_ request: MacReport.Request, read: FinancialEngineRead, now: Date) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(now, format: .dateTime.month(.wide).year()).font(Font.allo(.body, weight: .medium))
            if let report, report.request == request {
                MacCashSummary(report: report)
            } else if failed {
                Text("Some values are unavailable.")
                Button("Retry") { Task { await load(request, read: read, now: now) } }
            } else {
                ProgressView()
            }
        }
        .task(id: request) { await load(request, read: read, now: now) }
    }

    private func load(_ request: MacReport.Request, read: FinancialEngineRead, now: Date) async {
        failed = false
        do {
            let result = try await MacReport.load(request, read: read, now: now)
            guard !Task.isCancelled, request.basis == ledger.read?.basis else { return }
            report = result
        } catch {
            if !Task.isCancelled { failed = true }
        }
    }
}
