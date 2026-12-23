#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeAnalyticsComparisonPage: View {
        private enum Span: Hashable { case week, month }

        let comparison: NativeAnalyticsWeekComparison?
        @State private var span = Span.week
        @State private var before: NativeChangeBridgeFigure?
        @State private var turn = 0.0
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeAnalytics) private var analytics
        @Environment(\.nativeOverviewRouteRoot) private var routeRoot
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.nativeOverviewSnapshotSession) private var snapshots
        @Figures private var figures

        private var month: NativeOverviewMonthChange? {
            snapshots?.snapshot?.month.flatMap { $0.comparesMonths ? $0 : nil }
        }
        private var showsWeek: Bool { comparison != nil && (span == .week || month == nil) }
        private var hours: NativeAnalyticsWeekHours? { comparison.flatMap { NativeAnalyticsWeekHours.of($0, figures) } }

        var body: some View {
            LumenList {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else {
                    if comparison != nil, month != nil { picker }
                    if comparison == nil {
                        Text.shell("No complete comparison is available in this scope.")
                            .accessibilityIdentifier("native.analytics.comparison.none")
                    }
                    if let comparison, showsWeek {
                        week(comparison)
                    } else if let month {
                        content(.init(month), sentence: words(month)) {
                            ledger.spaceID.overviewRoute(
                                in: routeRoot, .monthChangeRecords(categoryID: $0?.rawValue))
                        }
                    }
                }
            }
            .accessibilityIdentifier("native.analytics.comparison")
            .navigationTitle(Text.shell("Compare periods")).toolbarTitleDisplayMode(.inline)
        }

        @ViewBuilder private var picker: some View {
            let picker = Picker(
                selection: Binding {
                    span
                } set: {
                    show($0)
                }
            ) {
                Text.shell("Week").tag(Span.week)
                Text.shell("Month").tag(Span.month)
            } label: {
                Text.shell("Period")
            }
            Group {
                if textSize.isAccessibilitySize {
                    picker.pickerStyle(.menu)
                } else {
                    picker.pickerStyle(.segmented)
                }
            }
            .lumenOpenRows().accessibilityIdentifier("native.analytics.comparison.span")
        }

        private func show(_ next: Span) {
            guard next != span else { return }
            let current =
                showsWeek ? comparison.map { NativePeriodChange($0, hours: hours) } : month.map { .init($0) }
            before = current?.figure(in: ledger.book)
            guard !reduceMotion, before != nil else {
                withAnimation(Motion.fade) { span = next }
                return
            }
            withAnimation(Motion.lumen) {
                span = next; turn += 1
            }
        }

        private func words(_ month: NativeOverviewMonthChange) -> NativePeriodChange.Words {
            (
                NativeOverviewMonthText.change(month, locale: locale, spoken: false),
                NativeOverviewMonthText.change(month, locale: locale, spoken: true)
            )
        }

        private func week(_ comparison: NativeAnalyticsWeekComparison) -> some View {
            content(
                .init(comparison, hours: hours),
                sentence: NativeAnalyticsText.sentence(comparison, change: hours?.change, locale: locale)
            ) {
                ShellRoute.analytics(.comparisonCategory(categoryID: $0?.rawValue))
            }
        }

        @ViewBuilder private func content(
            _ change: NativePeriodChange, sentence: NativePeriodChange.Words,
            route: @escaping (EntityID<VeyrandiCore.Category>?) -> ShellRoute
        ) -> some View {
            Section {
                NativePeriodChangeLead(
                    sentence: sentence, change: change, figure: change.figure(in: ledger.book), old: before, turn: turn)
                if showsWeek, comparison?.holdsImported == true { NativeImportedHistoryLine() }
                if showsWeek, let comparison, let input = analytics?.input {
                    NativeAskAboutButton(scope: .init(weeks: comparison, input: input), subject: "Week over week")
                        .accessibilityIdentifier("native.analytics.weekOverWeek.ask")
                }
            } footer: {
                if showsWeek {
                    Text.shell("Net expense of two complete weeks, by financial date.")
                        .foregroundStyle(Lumen.secondaryInk)
                }
            }
            if !change.rows.isEmpty {
                let scale = OverviewSignedScale(change.rows.map(\.size))
                Section {
                    ForEach(change.rows, id: \.categoryID) { row in
                        NavigationLink(value: route(row.categoryID)) {
                            NativePeriodChangeRow(
                                row: row, category: NativePeriodChange.category(row.categoryID, in: ledger.book),
                                scale: scale)
                        }
                        .accessibilityIdentifier(
                            "native.analytics.comparison.category."
                                + (row.categoryID?.rawValue.uuidString ?? "none"))
                    }
                } header: {
                    Text.shell(showsWeek ? "Category contributions to change" : "Change by category")
                        .foregroundStyle(Lumen.secondaryInk)
                }
            }
        }
    }
#endif
