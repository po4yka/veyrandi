#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Dated Core calculations and their accepted original sources, shared by Overview and Analytics.
    struct NativeCashFlowPanel: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        let root: RootDestination
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.nativeCurrencySession) private var currencySession
        @Environment(\.amountsHidden) private var hidden
        @State private var start = Calendar.current.dateInterval(of: .month, for: Date())?.start ?? Date()
        @State private var end = Date()
        @State private var appliedReference: Date?
        @State private var result: FinancialCalculationResult<FinancialReport>?
        @State private var failure = false
        @State private var showSources = false

        private var input: NativeCashFlowInput? {
            guard let read = ledger.financialRead, let preferences = currencySession?.value,
                let currency = preferences.reportingCurrency, let first = NativeFinancialDay.from(start),
                let last = NativeFinancialDay.from(end), let cutoff = NativeFinancialDay.current(referenceDate),
                let period = try? FinancialDateRange(start: first, end: last)
            else { return nil }
            return .init(read: read, period: period, cutoff: cutoff, currency: currency, rates: preferences.activeRates)
        }

        private var currentResult: FinancialCalculationResult<FinancialReport>? {
            guard let result, let input, result.context.basis == input.read.basis, result.queryMatches(input) else {
                return nil
            }
            return result
        }

        private var summary: DifferenceSummary? {
            currentResult.flatMap { try? NativeDifferenceProjection.summary($0, hidden: hidden) }
        }

        var body: some View {
            Section {
                DisclosureGroup {
                    DatePicker(selection: $start, displayedComponents: .date) { Text.shell("From date") }
                    DatePicker(selection: $end, displayedComponents: .date) { Text.shell("Through date") }
                } label: {
                    Text.shell("Report period")
                }
                if let input {
                    if let result = currentResult, let summary {
                        DifferenceCard(summary: summary, surface: .lead) { intent in
                            switch intent {
                            case .hideAmounts: shell.setAmountsHidden(true)
                            case .showAmounts: shell.setAmountsHidden(false)
                            case .addTransaction: shell.present(.add, from: "native.report.difference")
                            case .addRate, .conversionBasis:
                                shell.present(.settings, from: "native.report.difference")
                            default: showSources = true
                            }
                        }
                        .accessibilityIdentifier("native.report.difference")
                        .returnSheetFocus(destination: root, origin: "native.report.difference")
                        if showSources, let report = result.value { sources(report, book: input.read.ledger) }
                    } else if failure || currentResult != nil {
                        Text.shell("The report could not be calculated. Check its source and period.")
                    } else {
                        ProgressView().accessibilityIdentifier("native.report.loading")
                    }
                } else {
                    Text.shell("Choose a reporting currency and a valid report period.")
                    Button {
                        shell.present(.settings, from: "native.report.currencySettings")
                    } label: {
                        Text.shell("Currency and rates")
                    }
                    .buttonStyle(.actionCapsule)
                }
            } header: {
                Text.shell("Cash flow")
            }
            .task(id: referenceDate) {
                // Example mode opens on the month of its reference day, where the example records are.
                if let referenceDate, appliedReference != referenceDate {
                    appliedReference = referenceDate
                    start = Calendar.current.dateInterval(of: .month, for: referenceDate)?.start ?? referenceDate
                    end = referenceDate
                }
            }
            .task(id: input) { await calculate(input) }
        }

        private func calculate(_ input: NativeCashFlowInput?) async {
            result = nil; failure = false
            guard let input else { return }
            let worker = Task.detached(priority: .userInitiated) {
                try NativeFinancialReport.calculate(
                    read: input.read, query: .init(period: input.period), cutoff: input.cutoff,
                    reportingCurrency: input.currency, rates: input.rates)
            }
            await withTaskCancellationHandler {
                do {
                    let calculated = try await worker.value
                    guard !Task.isCancelled else { return }
                    result = calculated
                } catch {
                    guard !Task.isCancelled else { return }
                    failure = true
                }
            } onCancel: {
                worker.cancel()
            }
        }

        @ViewBuilder private func sources(_ report: FinancialReport, book: LedgerBook) -> some View {
            let identities = Set(report.rows.map(\.event.id))
            let events = book.events.filter { identities.contains($0.id) }
            if events.isEmpty {
                Text.shell("No matching records")
            } else {
                ForEach(events, id: \.id) { event in
                    Button {
                        shell.open(
                            .transactionEvent(root: root, spaceID: book.spaceID.rawValue, eventID: event.id.rawValue))
                    } label: {
                        NativeTransactionRow(event: event).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("native.report.source.\(event.id.rawValue.uuidString)")
                }
            }
        }
    }

    struct NativeCashFlowInput: Hashable, Sendable {
        let read: FinancialEngineRead
        let period: FinancialDateRange
        let cutoff: FinancialDate
        let currency: Currency
        let rates: [ExchangeRateBasis]
    }

    extension FinancialCalculationResult where Value == FinancialReport {
        fileprivate func queryMatches(_ input: NativeCashFlowInput) -> Bool {
            value?.query.period == input.period && context.cutoff == input.cutoff
                && context.reportingCurrency == input.currency
                && context.rates
                    == input.rates.sorted {
                        $0.id.rawValue.uuidString < $1.id.rawValue.uuidString
                    }
        }
    }
#endif
