#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// A Lumen card when `active`; the plain content otherwise.
    struct LumenCardIf: ViewModifier {
        let active: Bool
        func body(content: Content) -> some View {
            if active { content.lumenCard() } else { content }
        }
    }

    struct NativeOverviewCashFlow: View {
        @Environment(\.nativeOverviewRouteRoot) private var routeRoot
        let snapshot: NativeOverviewSnapshot
        var lead = true
        var showSummary = true
        let motion: NativeOverviewChartMotion
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(\.nativeOverviewSnapshotSession) private var snapshots
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.nativePalette) private var palette
        @State private var selected: FinancialDate?
        @State private var preview: FinancialDate?
        @State private var parts: [NativeOverviewCategory] = []
        @State private var conversion = false
        @State private var addRate = false
        private var mode: NativeOverviewCashFlowMode {
            content?.value?.cashFlowMode ?? .overTime
        }

        private var summary: DifferenceSummary? {
            try? snapshot.differenceSummary(hidden: hidden, locale: locale)
        }

        var body: some View {
            // The lead hero sits on the open page over the aurora, and the chart is a card under it. Elsewhere the
            // whole block is one card.
            VStack(alignment: .leading, spacing: lead ? Lumen.cardGap : 20) {
                if showSummary, let summary {
                    NativeOverviewHero(
                        summary: summary, snapshot: snapshot, surface: lead ? .lead : .page, onIntent: handle
                    )
                    .returnSheetFocus(destination: .overview, origin: "summary.difference")
                }
                VStack(alignment: .leading, spacing: 16) {
                    modeControl
                        .disabled(content?.value == nil || content?.isSaving == true || content?.isLoading == true)
                    // A mode switch crossfades the two charts; the outgoing chart blurs out as the new one settles.
                    // Reduce Motion keeps a plain fade.
                    VStack(alignment: .leading, spacing: 16) { chartContent }
                        .id(mode)
                        .transition(reduceMotion ? .opacity : AnyTransition(.blurReplace))
                }
                .animation(
                    reduceMotion ? Motion.settle(Motion.reduced) : Motion.fade, value: mode
                )
                .modifier(LumenCardIf(active: lead))
            }
            .modifier(LumenCardIf(active: !lead))
            .sheet(isPresented: $conversion) { NativeOverviewCurrencySheet(addRate: addRate) }
            .onChange(of: snapshots?.selectedDay) { _, day in
                guard let day else { return }
                selected = day
                snapshots?.selectedDay = nil
            }
            .onChange(of: snapshot.query.period) { _, _ in
                selected = nil; preview = nil
            }
            .onChange(of: snapshot.query.reportingCurrency) { _, _ in
                selected = nil; preview = nil
            }
            .onChange(of: snapshot.basis) { _, _ in
                selected = nil; preview = nil
            }
        }

        private func handle(_ intent: DifferenceCardIntent) {
            switch intent {
            case .openDetail: shell.open(ledger.spaceID.overviewRoute(in: routeRoot, .cashFlowDetail))
            case let .openCategory(id):
                if let category = snapshot.categories.first(where: { $0.categoryID == id }) {
                    let selector = OverviewRouteResolution.selector(for: category, scope: .month)
                    shell.open(ledger.spaceID.overviewRoute(in: routeRoot, .categoryRecords(selector)))
                }
            case .conversionBasis: addRate = false; conversion = true
            case .showAsList:
                shell.open(ledger.spaceID.overviewRoute(in: routeRoot, mode == .flow ? .flowList : .days(.month)))
            case .hideAmounts: shell.setAmountsHidden(true)
            case .showAmounts: shell.setAmountsHidden(false)
            case .addTransaction: shell.present(.add, from: "summary.difference")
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
                // The parts change with the selection, so they sit under the plot and its scrubber. The readout,
                // the plot, and the scrubber keep their places during a scrub.
                readoutParts
                if let selected {
                    selectionActions(selected)
                }
                NavigationLink(value: ledger.spaceID.overviewRoute(in: routeRoot, .days(.month))) {
                    Text.shell("Show days as a list")
                }
                .buttonStyle(.actionCapsule).accessibilityIdentifier("native.overview.days")
            } else {
                NativeOverviewFlowChart(snapshot: snapshot, motion: motion)
                NavigationLink(value: ledger.spaceID.overviewRoute(in: routeRoot, .flowList)) {
                    Text.shell("Show flow as a list")
                }
                .buttonStyle(.actionCapsule)
            }
        }

    }

    extension NativeOverviewCashFlow {
        private var displayedDay: FinancialDate? {
            preview ?? selected
        }

        /// The record count and the two actions of a selected day share one line when they fit; then the two actions
        /// share a line; at large text sizes each takes its own line.
        private func selectionActions(_ day: FinancialDate) -> some View {
            let count = Text.shell("\(snapshot.days.first { $0.date == day }?.eventIDs.count ?? 0) records")
                .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
            let buttons = Group {
                NavigationLink(value: ledger.spaceID.overviewRoute(in: routeRoot, .dayRecords(day))) {
                    Text.shell("Show operations")
                }
                .buttonStyle(.actionCapsule).accessibilityIdentifier("native.overview.day.records")
                Button {
                    selected = nil
                } label: {
                    Text.shell("Clear selection")
                }
                .buttonStyle(.actionCapsule)
            }
            return ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    count.fixedSize()
                    Spacer(minLength: 4)
                    buttons.fixedSize()
                }
                VStack(alignment: .leading, spacing: 8) {
                    count
                    HStack(spacing: 8) { buttons.fixedSize() }
                }
                VStack(alignment: .leading, spacing: 8) {
                    count
                    buttons
                }
            }
        }

        private var readout: some View {
            VStack(alignment: .leading, spacing: 4) {
                // Three lines, always: the label, the figure, the scope. They keep one place and one size at rest
                // and with a selection, so a scrub changes only the words and the digits.
                if let displayedDay, let day = snapshot.days.first(where: { $0.date == displayedDay }) {
                    if let date = NativeFinancialDay.display(day.date) {
                        Text(date, format: .dateTime.weekday(.wide).day().month())
                            .font(.subheadline.weight(.semibold)).foregroundStyle(tint)
                    }
                    figure(
                        LumenMoneyText(
                            money: day.complete ? OverviewPresentation.money(day.netSpending) : nil,
                            currency: snapshot.query.reportingCurrency, size: figureSize, estimated: day.isEstimated)
                    )
                    .accessibilityIdentifier("native.overview.day.amount")
                } else {
                    VStack(alignment: .leading, spacing: 4) {
                        Text.shell("Daily average").font(.subheadline.weight(.semibold))
                            .foregroundStyle(OverviewColors.secondaryLabel)
                        figure(restingAverage)
                    }
                    .accessibilityElement(children: .combine)
                }
                Text(
                    verbatim: OverviewPresentation.period(coveredPeriod, locale: locale) + " · "
                        + snapshot.query.reportingCurrency.code
                )
                .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                .accessibilityIdentifier("native.overview.scope")
            }
        }

        /// A card figure where the chart is its own card or has no hero; a row figure under a hero in the same card,
        /// so that card keeps one hero.
        private var figureSize: LumenMoneyText.Size {
            lead || !showSummary ? .card : .row
        }

        private var tint: Color {
            Color(ShellTint.assetName(for: palette), bundle: .module)
        }

        /// A long amount at a large text size scrolls, as the readout parts do; it never truncates.
        private func figure(_ text: LumenMoneyText) -> some View {
            ViewThatFits(in: .horizontal) {
                text.fixedSize(horizontal: true, vertical: true)
                ScrollView(.horizontal) { text.fixedSize(horizontal: true, vertical: true) }
                    .scrollIndicators(.hidden).fixedSize(horizontal: false, vertical: true)
            }
        }

        private var restingAverage: LumenMoneyText {
            LumenMoneyText(
                money: snapshot.report.value?.flowTotalsComplete == true
                    ? OverviewPresentation.money(snapshot.report.value?.totals.averageDailySpending) : nil,
                currency: snapshot.query.reportingCurrency, size: figureSize,
                estimated: snapshot.overviewEstimate(snapshot.report.value?.totals.averageDailySpending))
        }

        @ViewBuilder private var monthParts: some View {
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

        private var coveredPeriod: FinancialDateRange {
            OverviewPresentation.coveredPeriod(snapshot.query)
        }

        @ViewBuilder private var readoutParts: some View {
            if !hidden {
                if let displayedDay, let day = snapshot.days.first(where: { $0.date == displayedDay }) {
                    if !parts.isEmpty || day.income.value.isPositive {
                        VStack(alignment: .leading, spacing: 6) {
                            if !parts.isEmpty { NativeOverviewDayLegend(categories: parts) }
                            if day.income.value.isPositive {
                                NativeOverviewReadoutPart(
                                    label: "Income", money: OverviewPresentation.money(day.income),
                                    estimated: day.isEstimated, positive: true)
                            }
                        }
                    }
                } else if !showSummary || !NativeOverviewHero.showsFlow(of: snapshot, hidden: hidden) {
                    // The hero says the month income and spending when it can; otherwise the readout says them.
                    // The parts share one line when it fits, as the line of parts of the Health header.
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .firstTextBaseline, spacing: 14) { monthParts }
                        VStack(alignment: .leading, spacing: 4) { monthParts }
                    }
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
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            name.fixedSize(horizontal: true, vertical: true)
                            value.fixedSize(horizontal: true, vertical: true)
                        }
                        vertical
                    }
                }
            }
            .font(.subheadline)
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
                // A compact control with the measure of the chart beside it, as the chart head.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) {
                        modePicker
                        Spacer(minLength: 0)
                        modeCaption
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        modePicker
                        modeCaption
                    }
                }
            }
        }

        private var modePicker: some View {
            Picker(selection: Binding(get: { mode }, set: saveMode)) {
                Text.shell("Over time").tag(NativeOverviewCashFlowMode.overTime)
                Text.shell("Flow").tag(NativeOverviewCashFlowMode.flow)
            } label: {
                Text.shell("Cash flow view")
            }
            .pickerStyle(.segmented).fixedSize().accessibilityIdentifier("native.overview.mode")
        }

        private var modeCaption: some View {
            Text.shell(mode == .flow ? "Income and expense" : "Daily expense")
                .font(.footnote).foregroundStyle(OverviewColors.secondaryLabel).fixedSize()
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
            // Only the chart that the switch shows replays its entrance.
            motion.request([mode == .overTime ? .overTime : .flow])
            selected = nil
            Task {
                guard let content, let value = content.value else { return }
                _ = await content.saveLayout(blocks: value.blocks, mode: mode, expectedRevision: value.revision)
            }
        }
    }

#endif
