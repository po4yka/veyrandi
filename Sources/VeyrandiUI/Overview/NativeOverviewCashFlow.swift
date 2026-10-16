#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewCashFlow: View {
        let snapshot: NativeOverviewSnapshot
        var lead = true
        var showSummary = true
        let motion: NativeOverviewChartMotion
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize
        @State private var selected: FinancialDate?
        @State private var preview: FinancialDate?
        @State private var parts: [NativeOverviewCategory] = []
        @State private var details = false
        @State private var days = false
        @State private var flowList = false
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
                if showSummary, let summary {
                    DifferenceCard(summary: summary, surface: lead ? .lead : .page, onIntent: handle)
                }
                modeControl
                    .disabled(content?.value == nil || content?.isSaving == true || content?.isLoading == true)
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
            .navigationDestination(isPresented: $flowList) { NativeOverviewCashFlowList(snapshot: snapshot) }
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
            case .showAsList:
                if mode == .flow { flowList = true } else { days = true }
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
                        .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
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
                    NativeOverviewCashFlowList(snapshot: snapshot)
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
                    VStack(alignment: .leading, spacing: 4) {
                        Text.shell("Daily average").font(.subheadline).foregroundStyle(OverviewColors.secondaryLabel)
                        OverviewAmount(
                            money: snapshot.report.value?.flowTotalsComplete == true
                                ? OverviewPresentation.money(snapshot.report.value?.totals.averageDailySpending) : nil,
                            prominent: true,
                            estimated: snapshot.overviewEstimate(snapshot.report.value?.totals.averageDailySpending)
                        )
                    }
                    .accessibilityElement(children: .combine)
                }
                Text(
                    verbatim: OverviewPresentation.period(coveredPeriod, locale: locale) + " · "
                        + snapshot.query.reportingCurrency.code
                )
                .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                readoutParts
            }
        }

        private var coveredPeriod: FinancialDateRange {
            OverviewPresentation.coveredPeriod(snapshot.query)
        }

        @ViewBuilder private var readoutParts: some View {
            if !hidden {
                if let displayedDay, let day = snapshot.days.first(where: { $0.date == displayedDay }) {
                    NativeOverviewDayLegend(categories: parts)
                    if day.income.value.isPositive {
                        NativeOverviewReadoutPart(
                            label: "Income", money: OverviewPresentation.money(day.income),
                            estimated: day.isEstimated, positive: true)
                    }
                } else {
                    NativeOverviewReadoutPart(
                        label: "Spent",
                        money: snapshot.report.value?.flowTotalsComplete == true
                            ? OverviewPresentation.money(snapshot.report.value?.totals.netSpending) : nil,
                        estimated: snapshot.overviewEstimate(snapshot.report.value?.totals.netSpending))
                    NativeOverviewReadoutPart(
                        label: "Income",
                        money: snapshot.report.value?.flowTotalsComplete == true
                            ? OverviewPresentation.money(snapshot.report.value?.totals.income) : nil,
                        estimated: snapshot.overviewEstimate(snapshot.report.value?.totals.income), positive: true)
                }
            }
        }

    }

    private struct NativeOverviewReadoutPart: View {
        let label: LocalizedStringKey
        let money: Money?
        let estimated: Bool
        var positive = false
        @Environment(\.locale) private var locale
        @Environment(\.nativePalette) private var palette
        @Environment(\.dynamicTypeSize) private var textSize
        @ScaledMetric(relativeTo: .body) private var lineHeight: CGFloat = 24

        private var color: Color { positive ? OverviewColors(palette: palette).positive : .primary }
        var body: some View {
            Group {
                if textSize.isAccessibilitySize {
                    vertical
                } else {
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            name.fixedSize(horizontal: true, vertical: true)
                            Spacer(minLength: 0)
                            value.fixedSize(horizontal: true, vertical: true)
                        }
                        vertical
                    }
                }
            }
            .font(.body)
            .accessibilityElement(children: .combine)
        }

        private var name: some View {
            HStack(spacing: 6) {
                if positive { Circle().fill(color).frame(width: 7, height: 7).accessibilityHidden(true) }
                Text.shell(label)
            }
            .foregroundStyle(color)
        }

        private var vertical: some View {
            VStack(alignment: .leading, spacing: 4) {
                name
                ViewThatFits(in: .horizontal) {
                    value.fixedSize(horizontal: true, vertical: true)
                    ScrollView(.horizontal) { value.fixedSize(horizontal: true, vertical: true) }
                        .scrollIndicators(.hidden).frame(height: lineHeight)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }

        private var value: some View {
            Group {
                if let money {
                    Text(verbatim: (estimated ? "≈\u{00A0}" : "") + Localizer(locale: locale).money(money))
                } else {
                    Text.shell("Unavailable")
                }
            }
            .monospacedDigit().lineLimit(1).foregroundStyle(color)
            .accessibilityLabel(Text(verbatim: spoken))
        }

        private var spoken: String {
            guard let money else { return Localizer(locale: locale)("Unavailable") }
            return OverviewPresentation.spoken(money, estimated: estimated, locale: locale)
        }
    }

    private extension NativeOverviewCashFlow {
        @ViewBuilder var modeControl: some View {
            if textSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 8) {
                    modeChoice(.overTime, key: "Over time", identifier: "native.overview.mode.overTime")
                    modeChoice(.flow, key: "Flow", identifier: "native.overview.mode.flow")
                }
                .accessibilityElement(children: .contain)
                .accessibilityLabel(Text.shell("Cash flow view"))
                .accessibilityIdentifier("native.overview.mode")
            } else {
                Picker(selection: Binding(get: { mode }, set: saveMode)) {
                    Text.shell("Over time").tag(NativeOverviewCashFlowMode.overTime)
                    Text.shell("Flow").tag(NativeOverviewCashFlowMode.flow)
                } label: {
                    Text.shell("Cash flow view")
                }
                .pickerStyle(.segmented).accessibilityIdentifier("native.overview.mode")
            }
        }

        func modeChoice(
            _ choice: NativeOverviewCashFlowMode, key: LocalizedStringKey, identifier: String
        ) -> some View {
            Button {
                saveMode(choice)
            } label: {
                HStack {
                    Text.shell(key)
                    Spacer()
                    if mode == choice {
                        Image(systemName: "checkmark").accessibilityHidden(true)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text.shell(key))
            .accessibilityAddTraits(mode == choice ? .isSelected : [])
            .accessibilityIdentifier(identifier)
        }

        func saveMode(_ mode: NativeOverviewCashFlowMode) {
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

#endif
