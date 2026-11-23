#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The lead of Analytics: the Week, Month, and Year control, the expense, and its scope. The named period
    /// stepper sits beside the space Menu.
    struct NativeAnalyticsLead: View {
        let session: NativeAnalyticsSession
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(ShellState.self) private var shell

        private var today: FinancialDate? { NativeFinancialDay.from(referenceDate ?? Date()) }
        private var scope: NativeAnalyticsScope? {
            session.scope(today: today, referenceDate: referenceDate, locale: locale)
        }

        var body: some View {
            Section {
                if let scope, let today {
                    Picker(selection: rangeBinding) {
                        Text.shell("Week").tag(NativeAnalyticsRange.week)
                        Text.shell("Month").tag(NativeAnalyticsRange.month)
                        Text.shell("Year").tag(NativeAnalyticsRange.year)
                    } label: {
                        Text.shell("Period")
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("native.analytics.range")
                    figures(scope, today: today)
                }
            }
        }

        private var rangeBinding: Binding<NativeAnalyticsRange> {
            Binding(get: { session.range }, set: { session.range = $0 })
        }

        @ViewBuilder private func figures(_ scope: NativeAnalyticsScope, today: FinancialDate) -> some View {
            if let report = session.report {
                VStack(alignment: .leading, spacing: 4) {
                    Text.shell("Expense").font(.subheadline).foregroundStyle(OverviewColors.secondaryLabel)
                    LumenMoneyText(
                        money: OverviewPresentation.money(report.expense), currency: currency?.value?.reportingCurrency,
                        size: .hero, estimated: report.estimate.expense
                    )
                    .accessibilityIdentifier("native.analytics.expense")
                    Text(
                        verbatim: NativeAnalyticsText.caption(
                            status: scope.status(today: today), covered: report.covered, locale: locale)
                    )
                    .font(.subheadline).foregroundStyle(OverviewColors.secondaryLabel)
                    .accessibilityIdentifier("native.analytics.caption")
                }
            } else if session.failed {
                Text.shell("The report could not be calculated. Check its source and period.")
            } else if currency?.value?.reportingCurrency == nil {
                Text.shell("Choose a reporting currency and a valid report period.")
                Button {
                    shell.present(.settings, from: "native.report.currencySettings")
                } label: {
                    Text.shell("Currency and rates")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.report.currencySettings")
            } else if ledger.financialRead != nil {
                ProgressView().accessibilityIdentifier("native.analytics.loading")
            }
        }
    }

    enum NativeAnalyticsText {
        static func name(of scope: NativeAnalyticsScope, locale: Locale) -> String {
            guard let first = NativeFinancialDay.display(scope.period.start) else { return "" }
            switch scope.range {
            case .week: return OverviewPresentation.period(scope.period, locale: locale)
            case .month: return first.formatted(Date.FormatStyle(locale: locale).year().month(.abbreviated))
            case .year: return first.formatted(Date.FormatStyle(locale: locale).year())
            }
        }

        static func caption(
            status: NativeAnalyticsStatus, covered: FinancialDateRange, locale: Locale
        ) -> String {
            let localizer = Localizer(locale: locale)
            let dates = OverviewPresentation.period(covered, locale: locale)
            switch status {
            case .inProgress:
                let status = localizer("in progress")
                return status.prefix(1).localizedUppercase + status.dropFirst() + " · " + dates
            case .ended: return dates
            case .upcoming: return localizer("Upcoming") + " · " + dates
            }
        }

        /// The summary sentence of the comparison. It names the two weeks once, with no line break inside a figure.
        /// A converted or rounded figure inside a sentence or a caption keeps its mark.
        static func amount(_ money: Money, estimated: Bool, signed: Bool = false, locale: Locale) -> String {
            (estimated ? "≈\u{00A0}" : "") + Localizer(locale: locale).money(money, signed: signed)
        }

        static func sentence(_ comparison: NativeAnalyticsWeekComparison, locale: Locale) -> String {
            let localizer = Localizer(locale: locale)
            let first = OverviewPresentation.period(comparison.first, locale: locale)
            let second = OverviewPresentation.period(comparison.second, locale: locale)
            guard !comparison.change.value.isZero else {
                return localizer("Expense did not change from \(first) to \(second).")
            }
            let rose = comparison.change.value.isPositive
            let magnitude = try? ExactQuantity(value: .zero, unit: comparison.change.unit).subtracting(
                comparison.change)
            let money = OverviewPresentation.money(rose ? comparison.change : magnitude)
            let amount =
                (comparison.isEstimated ? "≈\u{00A0}" : "") + (money.map { localizer.money($0, signed: false) } ?? "")
            return rose
                ? localizer("Expense rose \(amount) from \(first) to \(second).")
                : localizer("Expense fell \(amount) from \(first) to \(second).")
        }
    }

    /// The named period stepper of Analytics beside the space Menu. The name opens a menu of every period with
    /// records.
    struct NativeAnalyticsPeriodStepper: View {
        let session: NativeAnalyticsSession
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale

        private var today: FinancialDate? { NativeFinancialDay.from(referenceDate ?? Date()) }

        private var bounds: NativeAnalyticsBounds? {
            guard let read = ledger.financialRead, let today else { return nil }
            return try? .init(read: read, today: today)
        }

        var body: some View {
            if let scope = session.scope(today: today, referenceDate: referenceDate, locale: locale) {
                let back = bounds?.canStepBack(from: scope) ?? false
                let forward = bounds?.canStepForward(from: scope) ?? false
                NativeRootPeriodStepper(
                    identifier: "native.analytics", canStepBack: back, canStepForward: forward,
                    backLabel: back ? Text.shell("Previous period") : Text.shell("No earlier records"),
                    forwardLabel: forward ? Text.shell("Next period") : Text.shell("No later records"),
                    step: { delta in
                        if let next = try? scope.stepped(by: delta) { session.anchor = next.period.start }
                    },
                    name: {
                        Menu {
                            ForEach(menuScopes, id: \.self) { item in
                                Button {
                                    session.anchor = item.period.start
                                } label: {
                                    Text(verbatim: NativeAnalyticsText.name(of: item, locale: locale))
                                }
                            }
                        } label: {
                            // The name alone is lower than the smallest touch target.
                            Text(verbatim: NativeAnalyticsText.name(of: scope, locale: locale))
                                .frame(minWidth: 44, minHeight: 44).contentShape(.rect)
                        }
                        .accessibilityIdentifier("native.analytics.period")
                    })
            }
        }

        private var menuScopes: [NativeAnalyticsScope] {
            let firstWeekday = NativeAnalyticsSession.firstWeekday(referenceDate: referenceDate, locale: locale)
            return (try? bounds?.scopes(range: session.range, firstWeekday: firstWeekday)) ?? []
        }
    }

    extension NativeAnalyticsSession {
        /// The week start of the example book is Monday; otherwise the person's calendar sets it.
        nonisolated static func firstWeekday(referenceDate: Date?, locale: Locale) -> Int {
            referenceDate == nil ? (NativeCalendarWeekStart.firstWeekday(locale) + 5) % 7 + 1 : 1
        }

        /// The selected period on the day `today`.
        func scope(today: FinancialDate?, referenceDate: Date?, locale: Locale) -> NativeAnalyticsScope? {
            guard let today else { return nil }
            return try? .init(
                range: range, containing: anchor ?? today,
                firstWeekday: Self.firstWeekday(referenceDate: referenceDate, locale: locale)
            )
        }
    }
#endif
