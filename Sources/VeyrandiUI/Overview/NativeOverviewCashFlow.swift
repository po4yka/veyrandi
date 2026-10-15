#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewCashFlow: View {
        let snapshot: NativeOverviewSnapshot
        var lead = true
        let motion: NativeOverviewChartMotion
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @State private var selected: FinancialDate?
        @State private var preview: FinancialDate?
        @State private var parts: [NativeOverviewCategory] = []
        @State private var details = false
        @State private var days = false
        @State private var categoryRecords: Set<EntityID<LedgerEvent>>?
        @State private var conversion = false
        @State private var addRate = false
        private var mode: NativeOverviewCashFlowMode {
            content?.value?.cashFlowMode ?? .overTime
        }

        private var summary: DifferenceSummary? {
            try? snapshot.differenceSummary(hidden: hidden, locale: locale)
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 20) {
                if let summary {
                    DifferenceCard(summary: summary, surface: lead ? .lead : .page, onIntent: handle)
                }
                Picker(selection: Binding(get: { mode }, set: saveMode)) {
                    Text.shell("Over time").tag(NativeOverviewCashFlowMode.overTime)
                    Text.shell("Flow").tag(NativeOverviewCashFlowMode.flow)
                } label: {
                    Text.shell("Cash flow view")
                }
                .pickerStyle(.segmented).accessibilityIdentifier("native.overview.mode")
                chartContent
                    .transition(.opacity)
                    .animation(reduceMotion ? nil : NativeOverviewMotion.fade, value: mode)
            }
            .padding(20)
            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 30))
            .navigationDestination(isPresented: $details) { NativeOverviewCashFlowDetail(snapshot: snapshot) }
            .navigationDestination(isPresented: $days) {
                NativeOverviewDaysList(snapshot: snapshot, weekly: false, selection: $selected)
            }
            .navigationDestination(isPresented: categoryPresented) {
                if let categoryRecords {
                    NativeOverviewSourceRecords(eventIDs: categoryRecords, title: "Category")
                }
            }
            .sheet(isPresented: $conversion) { NativeOverviewCurrencySheet(addRate: addRate) }
            .onChange(of: snapshot.query) { _, _ in
                selected = nil; preview = nil
            }
            .onChange(of: snapshot.basis) { _, _ in
                selected = nil; preview = nil
            }
        }

        private var categoryPresented: Binding<Bool> {
            .init(
                get: { categoryRecords != nil },
                set: {
                    if !$0 {
                        categoryRecords = nil
                    }
                })
        }

        private func handle(_ intent: DifferenceCardIntent) {
            switch intent {
            case .openDetail: details = true
            case let .openCategory(id):
                categoryRecords = Set(snapshot.categories.first { $0.categoryID == id }?.eventIDs ?? [])
            case .conversionBasis: addRate = false; conversion = true
            case .showAsList: days = true
            case .hideAmounts: shell.setAmountsHidden(true)
            case .showAmounts: shell.setAmountsHidden(false)
            case .addTransaction: shell.present(.add)
            case .addRate: addRate = true; conversion = true
            case .retry: Task { await ledger.load() }
            }
        }

        @ViewBuilder private var chartContent: some View {
            if mode == .overTime {
                readout
                NativeOverviewDailyChart(
                    snapshot: snapshot, selection: $selected, preview: $preview, parts: $parts, motion: motion
                )
                if let selected {
                    Text.shell("\(snapshot.days.first { $0.date == selected }?.eventIDs.count ?? 0) records")
                        .font(.caption).foregroundStyle(.secondary)
                    NavigationLink {
                        NativeOverviewSourceRecords(
                            eventIDs: Set(snapshot.days.first { $0.date == selected }?.eventIDs ?? []),
                            title: "Operations"
                        )
                    } label: {
                        Text.shell("Show operations")
                    }
                    .buttonStyle(.actionCapsule).accessibilityIdentifier("native.overview.day.records")
                    Button {
                        self.selected = nil
                    } label: {
                        Text.shell("Clear selection")
                    }
                    .buttonStyle(.actionCapsule)
                }
                NavigationLink {
                    NativeOverviewDaysList(snapshot: snapshot, weekly: false, selection: $selected)
                } label: {
                    Text.shell("Show days as a list")
                }
                .buttonStyle(.actionCapsule).accessibilityIdentifier("native.overview.days")
            } else {
                NativeOverviewFlowChart(snapshot: snapshot)
                NavigationLink {
                    NativeOverviewCashFlowDetail(snapshot: snapshot)
                } label: {
                    Text.shell("Show flow as a list")
                }
                .buttonStyle(.actionCapsule)
            }
        }

        private var displayedDay: FinancialDate? {
            preview ?? selected
        }

        private var readout: some View {
            VStack(alignment: .leading, spacing: 4) {
                if let displayedDay, let day = snapshot.days.first(where: { $0.date == displayedDay }) {
                    if let date = NativeFinancialDay.display(day.date) {
                        Text(date, format: .dateTime.weekday().day().month()).font(.subheadline)
                    }
                    OverviewAmount(
                        money: day.complete ? OverviewPresentation.money(day.netSpending) : nil, prominent: true,
                        estimated: day.isEstimated
                    )
                    .accessibilityIdentifier("native.overview.day.amount")
                } else {
                    Text.shell("Daily average").font(.subheadline).foregroundStyle(.secondary)
                    OverviewAmount(
                        money: snapshot.report.value?.flowTotalsComplete == true
                            ? OverviewPresentation.money(snapshot.report.value?.totals.averageDailySpending) : nil,
                        prominent: true,
                        estimated: snapshot.overviewEstimate(snapshot.report.value?.totals.averageDailySpending)
                    )
                }
                Text(
                    verbatim: OverviewPresentation.period(coveredPeriod, locale: locale) + " · "
                        + snapshot.query.reportingCurrency.code
                )
                .font(.caption).foregroundStyle(.secondary)
                readoutParts
            }
        }

        private var coveredPeriod: FinancialDateRange {
            (try? .init(start: snapshot.query.period.start, end: min(snapshot.query.period.end, snapshot.query.today)))
                ?? snapshot.query.period
        }

        @ViewBuilder private var readoutParts: some View {
            if !hidden {
                if let displayedDay, let day = snapshot.days.first(where: { $0.date == displayedDay }) {
                    NativeOverviewDayLegend(categories: parts)
                    if day.income.value.isPositive {
                        LabeledContent {
                            OverviewAmount(money: OverviewPresentation.money(day.income), estimated: day.isEstimated)
                        } label: {
                            Text.shell("Income")
                        }
                    }
                } else {
                    LabeledContent {
                        OverviewAmount(
                            money: snapshot.report.value?.flowTotalsComplete == true
                                ? OverviewPresentation.money(snapshot.report.value?.totals.netSpending) : nil,
                            estimated: snapshot.overviewEstimate(snapshot.report.value?.totals.netSpending)
                        )
                    } label: {
                        Text.shell("Spent")
                    }
                    LabeledContent {
                        OverviewAmount(
                            money: snapshot.report.value?.flowTotalsComplete == true
                                ? OverviewPresentation.money(snapshot.report.value?.totals.income) : nil,
                            estimated: snapshot.overviewEstimate(snapshot.report.value?.totals.income)
                        )
                    } label: {
                        Text.shell("Income")
                    }
                }
            }
        }

        private func saveMode(_ mode: NativeOverviewCashFlowMode) {
            if mode == .overTime {
                motion.request()
            }
            selected = nil
            Task {
                guard let content, let value = content.value else { return }
                _ = await content.saveLayout(blocks: value.blocks, mode: mode, expectedRevision: value.revision)
            }
        }
    }

    struct NativeOverviewCashFlowDetail: View {
        let snapshot: NativeOverviewSnapshot
        private var complete: Bool {
            snapshot.report.value?.flowTotalsComplete == true
        }

        var body: some View {
            List {
                LabeledContent {
                    OverviewAmount(
                        money: complete ? OverviewPresentation.money(snapshot.report.value?.totals.income) : nil,
                        estimated: snapshot.overviewEstimate(snapshot.report.value?.totals.income)
                    )
                } label: {
                    Text.shell("Income")
                }
                LabeledContent {
                    OverviewAmount(
                        money: complete ? OverviewPresentation.money(snapshot.report.value?.totals.netSpending) : nil,
                        estimated: snapshot.overviewEstimate(snapshot.report.value?.totals.netSpending)
                    )
                } label: {
                    Text.shell("Expense")
                }
                LabeledContent {
                    OverviewAmount(
                        money: complete ? OverviewPresentation.money(snapshot.report.value?.totals.savings) : nil,
                        signed: true, estimated: snapshot.overviewEstimate(snapshot.report.value?.totals.savings)
                    )
                } label: {
                    Text.shell("Difference")
                }
                categoryRows
                NavigationLink {
                    NativeOverviewSourceRecords(
                        eventIDs: Set(snapshot.report.value?.rows.map(\.event.id) ?? []), title: "Operations"
                    )
                } label: {
                    Text.shell("Show operations")
                }
            }
            .navigationTitle(Text.shell("Cash flow")).toolbarTitleDisplayMode(.inline)
        }

        private var categoryRows: some View {
            let groups = (try? NativeOverviewProjection.chartCategories(snapshot.categories)) ?? []
            return Section {
                ForEach(Array(groups.enumerated()), id: \.offset) { _, category in
                    NativeOverviewFlowSourceRow(category: category)
                }
            } header: {
                Text.shell("Categories")
            }
        }
    }
#endif
