#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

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
        @Environment(ShellState.self) var shell
        @Environment(\.amountsHidden) var hidden
        @Figures private var figures
        @Environment(\.locale) var locale
        @Environment(\.dynamicTypeSize) var textSize
        @Environment(\.nativePalette) var palette
        @State private var selected: FinancialDate?
        @State private var preview: FinancialDate?
        @State private var parts: [NativeOverviewCategory] = []
        @State private var conversion = false
        @State private var addRate = false
        @State private var shadow = false
        private var mode: NativeOverviewCashFlowMode { content?.value?.cashFlowMode ?? .overTime }

        private var summary: DifferenceSummary? {
            do {
                return try snapshot.differenceSummary(
                    hidden: hidden, locale: locale, figures: figures)
            } catch {
                NativeFailureLog.record("overview difference summary", error)
                return nil
            }
        }

        var showsHeroFlow: Bool {
            guard case let .loaded(totals)? = summary?.phase else { return false }
            return NativeOverviewHero.showsFlow(of: snapshot, hidden: hidden, life: totals.life)
        }

        private var simple: Bool {
            lead && showSummary && snapshot.usesSimpleOverview(blocks: content?.value?.blocks)
        }

        var body: some View {
            VStack(alignment: .leading, spacing: lead ? Lumen.cardGap : 20) {
                if showSummary, let summary {
                    NativeOverviewHero(
                        summary: summary, snapshot: snapshot, surface: lead ? .lead : .page,
                        simple: simple && !snapshot.needsFlowSummary,
                        onIntent: handle
                    )
                    .returnSheetFocus(destination: .overview, origin: "summary.difference")
                }
                if lead { NativeOverviewMonthAnswers(snapshot: snapshot, shadow: offersShadow ? $shadow : nil) }
                if simple {
                    NativeOverviewRecentRecords(snapshot: snapshot)
                } else {
                    VStack(alignment: .leading, spacing: 16) {
                        modeControl
                            .disabled(content?.value == nil || content?.isSaving == true || content?.isLoading == true)
                        VStack(alignment: .leading, spacing: 16) {
                            VStack(alignment: .leading, spacing: 16) { chartContent }
                                .id(mode)
                                .transition(
                                    .opacity.animation(reduceMotion ? Motion.settle(Motion.reduced) : Motion.fade))
                            listLink
                        }
                        .animation(reduceMotion ? nil : Motion.settle(), value: mode)
                    }
                    .modifier(LumenCardIf(active: lead))
                }
            }
            .modifier(LumenCardIf(active: !lead))
            .sheet(isPresented: $conversion) {
                NativeOverviewCurrencySheet(addRate: addRate, sources: summary?.rateSources ?? [])
            }
            .onChange(of: snapshots?.selectedDay) { _, day in
                guard let day else { return }
                selected = day
                snapshots?.selectedDay = nil
            }
            .onChange(of: snapshot.query.period) { resetSelection() }
            .onChange(of: snapshot.query.reportingCurrency) { resetSelection() }
            .onChange(of: snapshot.basis) { resetSelection() }
        }

        private func resetSelection() {
            selected = nil
            preview = nil
            shadow = false
        }
        private var offersShadow: Bool { !simple && mode == .overTime }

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
                let list: OverviewRoute = mode == .flow ? .flowList : .days(.month)
                shell.open(ledger.spaceID.overviewRoute(in: routeRoot, simple ? .periodRecords : list))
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
                    snapshot: snapshot, selection: $selected, preview: $preview, parts: $parts, motion: motion,
                    shadow: shadow
                )
                readoutParts
                if let selected { selectionActions(selected) }
            } else {
                NativeOverviewFlowChart(snapshot: snapshot, motion: motion)
            }
        }

        @ViewBuilder private var listLink: some View {
            if mode == .overTime {
                link("Show days as a list", to: .days(.month)).accessibilityIdentifier("native.overview.days")
            } else {
                link("Show flow as a list", to: .flowList)
            }
        }

        private func link(_ title: LocalizedStringKey, to route: OverviewRoute) -> some View {
            Button {
                shell.open(ledger.spaceID.overviewRoute(in: routeRoot, route))
            } label: {
                Text.shell(title)
            }
            .buttonStyle(.actionCapsule)
        }

    }

    extension NativeOverviewCashFlow {
        private var displayedDay: FinancialDate? { preview ?? selected }

        private func selectionActions(_ day: FinancialDate) -> some View {
            let count = Text.shell("\(snapshot.days.first { $0.date == day }?.eventIDs.count ?? 0) records")
                .font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
            let buttons = Group {
                link("Show operations", to: .dayRecords(day)).accessibilityIdentifier("native.overview.day.records")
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
                if let displayedDay, let day = snapshot.days.first(where: { $0.date == displayedDay }) {
                    if let date = NativeFinancialDay.display(day.date) {
                        Text(date, format: .dateTime.weekday(.wide).day().month())
                            .font(Font.allo(.subheadline, weight: .medium)).foregroundStyle(tint)
                    }
                    figure(
                        LumenMoneyText(
                            money: day.complete ? OverviewPresentation.money(day.netSpending) : nil,
                            currency: snapshot.query.reportingCurrency, size: figureSize,
                            estimated: day.expenseEstimated,
                            time: readoutFigureTime)
                    )
                    .accessibilityIdentifier("native.overview.day.amount")
                } else {
                    VStack(alignment: .leading, spacing: 4) {
                        Text.shell("Daily average").font(Font.allo(.subheadline, weight: .medium))
                            .foregroundStyle(OverviewColors.secondaryLabel)
                        figure(restingAverage)
                    }
                    .accessibilityElement(children: .combine)
                }
                Text(
                    verbatim: OverviewPresentation.scope(
                        coveredPeriod, currency: snapshot.query.reportingCurrency, time: readoutFigureTime != nil,
                        locale: locale)
                )
                .font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
                .accessibilityIdentifier("native.overview.scope")
            }
        }

        private var figureSize: LumenMoneyText.Size {
            lead || !showSummary ? .card : .row
        }

        private var tint: Color { Lumen.tint(palette) }

        private func figure(_ text: LumenMoneyText) -> some View {
            text.fittedFigure()
        }

        private var restingAverage: LumenMoneyText {
            LumenMoneyText(
                money: snapshot.report.value?.flowTotalsComplete == true
                    ? OverviewPresentation.money(snapshot.report.value?.totals.averageDailySpending) : nil,
                currency: snapshot.query.reportingCurrency, size: figureSize,
                estimated: snapshot.expenseUsesConversion
                    || OverviewPresentation.wasRounded(snapshot.report.value?.totals.averageDailySpending),
                time: averageTime)
        }

        @ViewBuilder private var monthParts: some View {
            NativeOverviewReadoutPart(
                label: "Spent",
                money: snapshot.report.value?.flowTotalsComplete == true
                    ? OverviewPresentation.money(snapshot.report.value?.totals.netSpending) : nil,
                estimated: snapshot.expenseEstimated, time: monthTime?[0])
            NativeOverviewReadoutPart(
                label: "Income",
                money: snapshot.report.value?.flowTotalsComplete == true
                    ? OverviewPresentation.money(snapshot.report.value?.totals.income) : nil,
                estimated: snapshot.incomeEstimated, positive: true,
                time: monthTime?[1])
        }

        private var dayFigures: FigureRenderer {
            NativeOverviewDailyTime(days: snapshot.days, figures: figures) == nil ? figures.inMoney : figures
        }

        private var readoutFigureTime: (shown: String, spoken: String)? {
            guard let displayedDay, let day = snapshot.days.first(where: { $0.date == displayedDay }) else {
                return averageTime
            }
            return day.time(dayFigures, parts: parts)?.spent
        }

        private var averageTime: (shown: String, spoken: String)? { dayFigures.showsTime ? monthTime?[2] : nil }

        private var monthTime: [(shown: String, spoken: String)]? {
            guard snapshot.report.value?.flowTotalsComplete == true else { return nil }
            return figures.measure { NativeOverviewReadoutTime(snapshot, basis: $0) }?
                .month(figures, estimates: snapshot.readoutEstimates)
        }

        private var coveredPeriod: FinancialDateRange {
            OverviewPresentation.coveredPeriod(snapshot.query)
        }

        @ViewBuilder private var readoutParts: some View {
            if !hidden {
                if let displayedDay, let day = snapshot.days.first(where: { $0.date == displayedDay }) {
                    ZStack(alignment: .topLeading) {
                        NativeOverviewScrubReserve(snapshot: snapshot).hidden().accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 8) {
                            if !parts.isEmpty {
                                NativeOverviewDayLegend(
                                    categories: parts, times: day.time(dayFigures, parts: parts)?.parts)
                            }
                            if day.income.value.isPositive {
                                NativeOverviewReadoutPart(
                                    label: "Income", money: OverviewPresentation.money(day.income),
                                    estimated: day.incomeEstimated, positive: true,
                                    time: day.time(dayFigures, parts: parts)?.income)
                            }
                        }
                    }
                } else if !showSummary || !showsHeroFlow {
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .firstTextBaseline, spacing: 14) { monthParts }
                        VStack(alignment: .leading, spacing: 4) { monthParts }
                    }
                }
            }
        }

    }

    private extension NativeOverviewCashFlow {
        @ViewBuilder var modeControl: some View {
            if textSize.isAccessibilitySize {
                modeRows
            } else {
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
                    modeRows
                }
            }
        }

        private var modeRows: some View {
            VStack(alignment: .leading, spacing: 8) {
                modeChoice(.overTime, key: "Over time", identifier: "native.overview.mode.overTime")
                modeChoice(.flow, key: "Flow", identifier: "native.overview.mode.flow")
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text.shell("Cash flow view"))
            .accessibilityIdentifier("native.overview.mode")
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
                .font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel).fixedSize()
        }

        func modeChoice(
            _ choice: NativeOverviewCashFlowMode, key: LocalizedStringKey, identifier: String
        ) -> some View {
            Button {
                saveMode(choice)
            } label: {
                HStack {
                    Text.shell(key).fixedSize(horizontal: false, vertical: true)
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
            guard mode != self.mode else { return }
            motion.request([mode == .overTime ? .overTime : .flow])
            resetSelection()
            Task {
                guard let content, let value = content.value else { return }
                _ = await content.saveLayout(blocks: value.blocks, mode: mode, expectedRevision: value.revision)
            }
        }
    }

#endif
