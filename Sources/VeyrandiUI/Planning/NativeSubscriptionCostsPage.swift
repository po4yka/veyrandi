#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The Subscription costs page (DESIGN.md section 5, owner decisions of 2026-10-11): the planned charges of the
    /// 12 calendar months after the month of today, from the schedules and the effective terms of the active
    /// subscriptions. The page reads the ledger and the reporting currency from the environment and computes the
    /// plan off the main actor, keyed on the read basis; a stale result is discarded. The route names the root of
    /// the stack that holds the page, and the subscriptions that the page opens are pushed in that stack.
    struct NativeSubscriptionCostsPage: View {
        let root: RootDestination
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @State private var state = NativeSubscriptionCostsState.loading

        private var request: NativeSubscriptionPlanRequest? {
            guard let read = ledger.financialRead, let today = NativeFinancialDay.from(referenceDate ?? Date()) else {
                return nil
            }
            return .init(
                basis: read.basis, today: today, currency: currency?.value?.reportingCurrency,
                rates: currency?.value?.activeRates ?? [], read: read)
        }

        var body: some View {
            Group {
                switch state {
                case .loaded(let data):
                    NativeSubscriptionCostsContent(
                        data: data, scope: .init(root: root, spaceID: ledger.spaceID.rawValue))
                case .loading: ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
                case .unavailable: List { Text.shell("Unavailable") }
                case .invalidRecords:
                    List { Text.shell("A subscription record is not valid, so the plan cannot be calculated.") }
                }
            }
            .navigationTitle(Text.shell("Subscription costs"))
            .toolbarTitleDisplayMode(.inline)
            .task(id: request?.key) { await load() }
        }

        private func load() async {
            guard let request else {
                state = .unavailable
                return
            }
            let task = Task.detached(priority: .userInitiated) { try request.calculate() }
            do {
                let data = try await withTaskCancellationHandler {
                    try await task.value
                } onCancel: {
                    task.cancel()
                }
                // A newer basis cancels this task; a cancelled result is never shown.
                guard !Task.isCancelled else { return }
                state = .loaded(data)
            } catch {
                guard !Task.isCancelled else { return }
                // A domain rule that rejects a record says why; any other failure stays unavailable.
                state = error is DomainValidationError ? .invalidRecords : .unavailable
            }
        }
    }

    enum NativeSubscriptionCostsState {
        case loading
        case loaded(NativeSubscriptionCostsData)
        case unavailable
        /// A domain rule rejected the records of a subscription, so no plan can be calculated.
        case invalidRecords
    }

    /// What the page shows for one read: the plan, the share of its average month in the recorded spending and
    /// income of the month of today, and the projections of the renewal calendar and the charge stream. The share is
    /// `nil` when the plan is incomplete or the month has neither base; the calendar and the stream are `nil` when
    /// the plan is incomplete or has no charge. They are made once, off the main actor, so a body never calculates.
    struct NativeSubscriptionCostsData: Sendable {
        let plan: NativeSubscriptionPlan
        let share: NativeSubscriptionMonthShare?
        let calendar: NativeSubscriptionCalendar?
        let stream: NativeSubscriptionStream?

        /// A calculation that throws is not hidden: the page shows the state of the failure.
        init(plan: NativeSubscriptionPlan, share: NativeSubscriptionMonthShare?) throws {
            self.plan = plan
            self.share = share
            calendar = try NativeSubscriptionCalendar.make(plan: plan)
            stream = try NativeSubscriptionStream.make(plan: plan)
        }
    }

    /// The inputs of one plan and the key that decides when it is stale.
    struct NativeSubscriptionPlanRequest: Sendable {
        struct Key: Hashable {
            let basis: CalculationReadBasis
            let today: FinancialDate
            let currency: Currency?
            let rates: [ExchangeRateBasis]
        }

        let basis: CalculationReadBasis
        let today: FinancialDate
        let currency: Currency?
        let rates: [ExchangeRateBasis]
        let read: FinancialEngineRead

        var key: Key { .init(basis: basis, today: today, currency: currency, rates: rates) }

        /// The plan, then the share of the month. A month report that cannot be calculated removes the share rows
        /// and nothing else: the plan does not depend on it.
        func calculate() throws -> NativeSubscriptionCostsData {
            let plan = try NativeSubscriptionPlan.make(
                plans: read.ledger.planning.subscriptions, today: today, reportingCurrency: currency)
            guard plan.isComplete, let average = plan.averageMonth, let planCurrency = plan.currency else {
                return try .init(plan: plan, share: nil)
            }
            let share = try? NativeSubscriptionMonthShare.calculate(
                read: read, today: today, currency: planCurrency, rates: rates, averageMonth: average)
            return try .init(plan: plan, share: share)
        }
    }

    /// The page for a computed plan. The view state (the mode and the selections) lives here and is thrown away
    /// with the page; nothing is written.
    struct NativeSubscriptionCostsContent: View {
        let data: NativeSubscriptionCostsData
        let scope: NativeSubscriptionCostsScope
        @State private var mode: NativeSubscriptionPlanMode
        @State private var month: String?
        @State private var subscription: String?
        @State private var period = NativeSubscriptionRowPeriod.year
        @State private var excluded: Set<EntityID<Subscription>> = []
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        private var text: NativeSubscriptionPlanText { .init(locale: locale) }
        private var plan: NativeSubscriptionPlan { data.plan }

        init(
            data: NativeSubscriptionCostsData, scope: NativeSubscriptionCostsScope,
            mode: NativeSubscriptionPlanMode = .month, month: String? = nil, subscription: String? = nil
        ) {
            self.data = data
            self.scope = scope
            _mode = State(initialValue: mode)
            _month = State(initialValue: month)
            _subscription = State(initialValue: subscription)
        }

        var body: some View {
            List {
                Section {
                    lead.listRowBackground(Color.clear).listRowSeparator(.hidden)
                        .listRowInsets(.init(top: 8, leading: 0, bottom: 8, trailing: 0))
                }
                if !hidden, mode == .month, let selected = month.flatMap(plan.month), !selected.charges.isEmpty {
                    Section {
                        NativeSubscriptionMonthCharges(month: selected, scope: scope)
                    } header: {
                        Text(verbatim: text.localized("Charges in \(text.monthName(selected.start))")).foregroundStyle(
                            OverviewColors.secondaryLabel)
                    }
                }
                if !hidden, mode == .subscription, let selected = selectedRow {
                    Section {
                        NavigationLink(value: scope.route(to: selected.subscriptionID)) {
                            Text(verbatim: text.localized("Open \(selected.name)"))
                        }
                        .accessibilityIdentifier("native.chart.subscriptionPlan.open")
                    }
                }
                NativeSubscriptionCostViews(
                    data: data, selectedMonth: month, selectMonth: selectMonth, excluded: $excluded)
                rowsSection
                NativeSubscriptionTypeSection(plan: plan)
                if !plan.otherCurrency.isEmpty {
                    Section {
                        NativeSubscriptionOtherCurrencyRows(rows: plan.otherCurrency, scope: scope)
                    } header: {
                        Text.shell("In another currency").foregroundStyle(OverviewColors.secondaryLabel)
                    } footer: {
                        Text.shell("These subscriptions are not converted. They stay out of the plot and the total.")
                    }
                }
            }
            .accessibilityIdentifier("native.chart.subscriptionPlan")
            .onChange(of: mode) {
                // The selection of the mode that was left clears. A calendar tile sets the month and the mode
                // together, so the month it selected stays.
                if mode == .month { subscription = nil } else { month = nil }
            }
        }

        /// The rows of the plan, with the control that switches their amounts between 12 months and a month.
        @ViewBuilder private var rowsSection: some View {
            if !plan.rows.isEmpty {
                Section {
                    if !hidden { NativeSubscriptionRowPeriodControl(period: $period) }
                    NativeSubscriptionPlanRows(plan: plan, period: period, scope: scope)
                } header: {
                    Text.shell("Planned by subscription").foregroundStyle(OverviewColors.secondaryLabel)
                        .accessibilityIdentifier("native.chart.subscriptionPlan.rows")
                } footer: {
                    Text.shell("From the terms of each subscription. Recorded payments do not change this plan.")
                }
            }
        }

        /// A calendar tile selects its month in the plan and shows the plan by month; a second tap clears it.
        private func selectMonth(_ key: String) {
            mode = .month
            month = month == key ? nil : key
        }

        private var lead: some View {
            VStack(alignment: .leading, spacing: 16) {
                header.padding(.horizontal, Self.inset)
                if hidden {
                    Text.shell("Amounts are hidden").font(.subheadline).foregroundStyle(OverviewColors.secondaryLabel)
                        .padding(.horizontal, Self.inset)
                } else if !plan.isComplete {
                    Text.shell("Some planned charges have no price. The plot and the total need every price.")
                        .font(.subheadline).foregroundStyle(OverviewColors.secondaryLabel)
                        .padding(.horizontal, Self.inset)
                } else if plan.hasPlottedCharges {
                    chart
                }
            }
        }

        /// The inset of the texts. The plot uses the full width of the row, so its labels sit on the row edge.
        private static let inset: CGFloat = 20

        @ViewBuilder private var header: some View {
            if plan.isComplete && !plan.hasPlottedCharges {
                // Nothing is planned in the plot currency: no total to show, only the range and the reason. Charges in
                // another currency are listed below, so the headline names the currency of the plot.
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: emptyHeadline).font(.title3.bold())
                    Text(verbatim: text.range(plan)).font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                }
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    Text.shell("Next 12 months").font(.subheadline).foregroundStyle(OverviewColors.secondaryLabel)
                    OverviewAmount(money: plan.isComplete ? plan.total : nil, prominent: true)
                        .accessibilityIdentifier("native.chart.subscriptionPlan.total")
                    Text(verbatim: text.caption(plan)).font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                    if let end = plan.endsOn {
                        Text(verbatim: text.planEnds(end))
                            .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                    }
                }
            }
        }

        private var emptyHeadline: String {
            guard !plan.otherCurrency.isEmpty, let code = plan.currency?.code else {
                return text.localized("No planned charges")
            }
            return text.localized("No planned charges in \(code)")
        }

        private var chart: some View {
            VStack(alignment: .leading, spacing: 16) {
                NativeSubscriptionPlanModeControl(mode: $mode).padding(.horizontal, Self.inset)
                VStack(alignment: .leading, spacing: 16) {
                    if mode == .subscription, plan.radial != .available {
                        // With fewer than three subscriptions the rows below are the plan; the note says why.
                        Text.shell("A radial plot needs at least three subscriptions. The rows below show each cost.")
                            .font(.subheadline).foregroundStyle(OverviewColors.secondaryLabel)
                            .padding(.horizontal, Self.inset)
                    } else {
                        NativeSubscriptionPlanReadout(plan: plan, mode: mode, month: month, subscription: subscription)
                            .padding(.horizontal, Self.inset)
                        plot
                        if hasSelection {
                            Button {
                                month = nil
                                subscription = nil
                            } label: {
                                Text.shell("Clear selection")
                            }
                            .buttonStyle(.actionCapsule).padding(.horizontal, Self.inset)
                        }
                    }
                }
                .id(mode)
                .transition(.opacity)
            }
            .animation(reduceMotion ? nil : Motion.fade, value: mode)
        }

        private var hasSelection: Bool {
            mode == .month ? month != nil : subscription != nil
        }

        /// The row of the selected spoke in By subscription.
        private var selectedRow: NativeSubscriptionPlanRow? {
            plan.rows.first { $0.subscriptionID.rawValue.uuidString == subscription }
        }

        @ViewBuilder private var plot: some View {
            switch mode {
            case .month:
                NativeRadialPlanChart(
                    items: monthItems, selection: $month, smooth: true, currency: plan.currency,
                    title: text.localized("Planned cost by month"), summary: text.summary(plan, mode: mode))
            case .subscription:
                NativeRadialPlanChart(
                    items: subscriptionItems, selection: $subscription, smooth: false, currency: plan.currency,
                    title: text.localized("Planned 12-month cost of each subscription"),
                    summary: text.summary(plan, mode: mode))
            }
        }

        private var monthItems: [NativeRadialPlanItem] {
            plan.months.map { month in
                .init(
                    id: month.id, value: OverviewPresentation.geometry(month.total),
                    mark: .month(text.monthMark(month.start)), name: text.monthTitle(month.start),
                    accessibilityLabel: text.monthLabel(month), spoken: text.spokenAmount(month.total))
            }
        }

        private var subscriptionItems: [NativeRadialPlanItem] {
            plan.rows.map { row in
                .init(
                    id: row.subscriptionID.rawValue.uuidString, value: OverviewPresentation.geometry(row.total),
                    mark: .initial(String(row.name.prefix(1))), name: row.name,
                    accessibilityLabel: text.subscriptionLabel(row), spoken: text.spokenAmount(row.total))
            }
        }
    }

    /// The By month and By subscription control. At accessibility text sizes it stacks as two rows.
    struct NativeSubscriptionPlanModeControl: View {
        @Binding var mode: NativeSubscriptionPlanMode
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            if textSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 8) {
                    choice(.month, key: "By month")
                    choice(.subscription, key: "By subscription")
                }
                .accessibilityElement(children: .contain)
                .accessibilityLabel(Text.shell("Show the plan"))
                .accessibilityIdentifier("native.chart.subscriptionPlan.mode")
            } else {
                Picker(selection: $mode) {
                    Text.shell("By month").tag(NativeSubscriptionPlanMode.month)
                    Text.shell("By subscription").tag(NativeSubscriptionPlanMode.subscription)
                } label: {
                    Text.shell("Show the plan")
                }
                .pickerStyle(.segmented).accessibilityIdentifier("native.chart.subscriptionPlan.mode")
            }
        }

        private func choice(_ choice: NativeSubscriptionPlanMode, key: LocalizedStringKey) -> some View {
            Button {
                mode = choice
            } label: {
                HStack {
                    Text.shell(key)
                    Spacer()
                    if mode == choice { Image(systemName: "checkmark").accessibilityHidden(true) }
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(mode == choice ? .isSelected : [])
            .accessibilityIdentifier("native.chart.subscriptionPlan.mode.\(choice.rawValue)")
        }
    }
#endif
