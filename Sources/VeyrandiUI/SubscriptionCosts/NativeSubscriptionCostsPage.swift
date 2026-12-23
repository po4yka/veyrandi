#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeSubscriptionCostsPage: View {
        let root: RootDestination
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @State private var state = NativeSubscriptionCostsState.loading

        private var request: NativeSubscriptionPlanRequest? {
            guard let read = ledger.financialRead, let today = ledger.financialDay(referenceDate) else {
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
                        data: data, scope: .init(root: root, spaceID: ledger.spaceID.rawValue), ask: ask(data))
                case .loading: ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
                case .unavailable:
                    List {
                        Group { Text.shell("Unavailable") }
                            .lumenOpenRows()
                    }
                case .invalidRecords:
                    List {
                        Group { Text.shell("A subscription record is not valid, so the plan cannot be calculated.") }
                            .lumenOpenRows()
                    }
                }
            }
            .lumenPage()
            .navigationTitle(Text.shell("Subscription costs"))
            .toolbarTitleDisplayMode(.inline)
            .task(id: request?.key) { await load() }
        }

        private func ask(_ data: NativeSubscriptionCostsData) -> ShellAIScopeRequest? {
            let plan = data.plan
            guard root == .analytics, plan.isComplete, plan.hasPlottedCharges, plan.otherCurrency.isEmpty,
                let currency = plan.total?.currency, let basis = ledger.financialRead?.basis
            else { return nil }
            return .init(year: plan.window, basis: basis, cutoff: data.today, currency: currency)
        }

        private func load() async {
            guard let request else {
                state = .unavailable
                return
            }
            do {
                let data = try await offMainActor { try request.calculate() }
                guard !Task.isCancelled else { return }
                state = .loaded(data)
            } catch {
                guard !Task.isCancelled else { return }
                state = error is DomainValidationError ? .invalidRecords : .unavailable
            }
        }
    }

    enum NativeSubscriptionCostsState {
        case loading
        case loaded(NativeSubscriptionCostsData)
        case unavailable
        case invalidRecords
    }

    struct NativeSubscriptionCostsData: Sendable {
        let plan: NativeSubscriptionPlan
        let share: NativeSubscriptionMonthShare?
        let clusters: [NativeChargeCluster]
        let stream: NativeSubscriptionStream?
        let today: FinancialDate

        init(plan: NativeSubscriptionPlan, share: NativeSubscriptionMonthShare?, today: FinancialDate) throws {
            self.plan = plan
            self.today = today
            self.share = share
            clusters = NativeChargeCluster.make(
                plan.months.map { month in
                    month.charges.map {
                        .init(
                            id: $0.id, subscriptionID: $0.subscriptionID, name: $0.name,
                            amount: OverviewPresentation.geometry($0.amount))
                    }
                })
            stream = try NativeSubscriptionStream.make(plan: plan)
        }
    }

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

        func calculate() throws -> NativeSubscriptionCostsData {
            let plan = try NativeSubscriptionPlan.make(
                plans: read.ledger.planning.subscriptions, today: today, reportingCurrency: currency)
            guard plan.isComplete, let average = plan.averageMonth, let planCurrency = plan.currency else {
                return try .init(plan: plan, share: nil, today: today)
            }
            let share = NativeSubscriptionMonthShare.calculateIfAvailable(
                read: read, today: today, currency: planCurrency, rates: rates, averageMonth: average)
            return try .init(plan: plan, share: share, today: today)
        }
    }

    private struct NativeSubscriptionShownPlan {
        let plan: NativeSubscriptionPlan
        let excluded: Set<EntityID<Subscription>>

        init(of full: NativeSubscriptionPlan, without switchedOff: Set<EntityID<Subscription>>) {
            let off = switchedOff.intersection(full.rows.map(\.id))
            do {
                plan = try full.without(off)
                excluded = off
            } catch {
                NativeFailureLog.record("subscription what-if plan", error)
                plan = full
                excluded = []
            }
        }
    }

    struct NativeSubscriptionCostsContent: View {
        let data: NativeSubscriptionCostsData
        let scope: NativeSubscriptionCostsScope
        var ask: ShellAIScopeRequest?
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
            data: NativeSubscriptionCostsData, scope: NativeSubscriptionCostsScope, ask: ShellAIScopeRequest? = nil,
            mode: NativeSubscriptionPlanMode = .month, month: String? = nil, subscription: String? = nil
        ) {
            self.data = data
            self.scope = scope
            self.ask = ask
            _mode = State(initialValue: mode)
            _month = State(initialValue: month)
            _subscription = State(initialValue: subscription)
        }

        var body: some View {
            let shown = NativeSubscriptionShownPlan(of: plan, without: excluded)
            let row = shown.plan.rows.first { $0.subscriptionID.rawValue.uuidString == subscription }
            List {
                Group {
                    Section {
                        lead(shown).listRowBackground(Color.clear).listRowSeparator(.hidden)
                            .listRowInsets(.init(top: 8, leading: 0, bottom: 8, trailing: 0))
                    }
                    if !hidden, plan.isComplete, plan.hasPlottedCharges {
                        NativeSubscriptionCalendarSection(
                            data: data, shown: shown.plan, focus: focus(row, in: shown.plan), month: month,
                            excluded: shown.excluded, select: selectMonth)
                        if hasSelection {
                            NativeSubscriptionSelectionSection(
                                month: month.flatMap(shown.plan.month), row: row, scope: scope, today: data.today
                            ) {
                                month = nil
                                subscription = nil
                            }
                        }
                    }
                    NativeSubscriptionCostViews(data: data, excluded: $excluded)
                    rowsSection
                    NativeSubscriptionTypeSection(plan: plan)
                    if !plan.otherCurrency.isEmpty {
                        Section {
                            NativeSubscriptionOtherCurrencyRows(
                                rows: plan.otherCurrency, scope: scope, today: data.today)
                        } header: {
                            Text.shell("In another currency").foregroundStyle(OverviewColors.secondaryLabel)
                        } footer: {
                            Text.shell(
                                "These subscriptions are not converted. They stay out of the plot and the total.")
                        }
                    }
                }
                .lumenListRows()
            }
            .accessibilityIdentifier("native.chart.subscriptionPlan")
            .onChange(of: mode) {
                if mode == .month { subscription = nil } else { month = nil }
            }
        }

        @ViewBuilder private var rowsSection: some View {
            if !plan.rows.isEmpty {
                Section {
                    if !hidden { NativeSubscriptionRowPeriodControl(period: $period) }
                    NativeSubscriptionPlanRows(plan: plan, period: period, scope: scope, today: data.today)
                } header: {
                    Text.shell("Planned by subscription").foregroundStyle(OverviewColors.secondaryLabel)
                        .accessibilityIdentifier("native.chart.subscriptionPlan.rows")
                } footer: {
                    Text.shell("From the terms of each subscription. Recorded payments do not change this plan.")
                }
            }
        }

        private func focus(
            _ row: NativeSubscriptionPlanRow?, in shown: NativeSubscriptionPlan
        ) -> NativeSubscriptionPlanRow? {
            guard mode == .subscription, plan.radial == .available else { return nil }
            return row ?? shown.largestRow
        }

        private func selectMonth(_ key: String) {
            mode = .month
            month = month == key ? nil : key
        }

        private func lead(_ shown: NativeSubscriptionShownPlan) -> some View {
            VStack(alignment: .leading, spacing: 16) {
                header.padding(.horizontal, Self.inset)
                if hidden {
                    Text.shell("Amounts are hidden").font(Font.allo(.subheadline)).foregroundStyle(
                        OverviewColors.secondaryLabel
                    )
                    .padding(.horizontal, Self.inset)
                } else if !plan.isComplete {
                    Text.shell("Some planned charges have no price. The plot and the total need every price.")
                        .font(Font.allo(.subheadline)).foregroundStyle(OverviewColors.secondaryLabel)
                        .padding(.horizontal, Self.inset)
                } else if plan.hasPlottedCharges {
                    chart(shown)
                }
                if let ask {
                    NativeAskAboutButton(scope: ask, subject: "Subscriptions a year").padding(.horizontal, Self.inset)
                        .accessibilityIdentifier("native.analytics.subscriptions.ask")
                }
            }
        }

        private static let inset: CGFloat = 20

        @ViewBuilder private var header: some View {
            if plan.isComplete && !plan.hasPlottedCharges {
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: emptyHeadline).font(Font.allo(.body, weight: .medium))
                    Text(verbatim: text.range(plan)).font(Font.allo(.footnote)).foregroundStyle(
                        OverviewColors.secondaryLabel)
                }
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    Text.shell("Next 12 months").font(Font.allo(.subheadline)).foregroundStyle(
                        OverviewColors.secondaryLabel)
                    NativeSubscriptionCostAmount(
                        money: plan.isComplete ? plan.total : nil, today: data.today, prominent: true
                    )
                    .accessibilityIdentifier("native.chart.subscriptionPlan.total")
                    Text(verbatim: text.caption(plan)).font(Font.allo(.footnote)).foregroundStyle(
                        OverviewColors.secondaryLabel)
                    if let end = plan.endsOn {
                        Text(verbatim: text.planEnds(end, cancelled: plan.cancelled))
                            .font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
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

        private func chart(_ shown: NativeSubscriptionShownPlan) -> some View {
            VStack(alignment: .leading, spacing: 16) {
                NativeSubscriptionPlanModeControl(mode: $mode).padding(.horizontal, Self.inset)
                VStack(alignment: .leading, spacing: 16) {
                    if mode == .subscription, plan.radial != .available {
                        Text.shell("A radial plot needs at least three subscriptions.")
                            .font(Font.allo(.subheadline)).foregroundStyle(OverviewColors.secondaryLabel)
                            .padding(.horizontal, Self.inset)
                    } else {
                        NativeSubscriptionPlanReadout(
                            plan: shown.plan, mode: mode, month: month, subscription: subscription,
                            today: data.today, whatIf: !shown.excluded.isEmpty
                        )
                        .padding(.horizontal, Self.inset)
                        plot(shown)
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

        @ViewBuilder private func plot(_ shown: NativeSubscriptionShownPlan) -> some View {
            let summary =
                (shown.excluded.isEmpty ? "" : text.localized("What if") + ". ")
                + text.summary(shown.plan, mode: mode)
            switch mode {
            case .month:
                NativeRadialPlanChart(
                    items: shown.plan.radialMonthItems(text: text), selection: $month, smooth: true,
                    currency: plan.currency,
                    title: text.localized("Planned cost by month"), summary: summary,
                    scale: plan.months.map { OverviewPresentation.geometry($0.total) }.max())
            case .subscription:
                NativeRadialPlanChart(
                    items: shown.plan.radialRowItems(in: plan.rows, text: text), selection: $subscription,
                    smooth: false,
                    currency: plan.currency,
                    title: text.localized("Planned 12-month cost of each subscription"), summary: summary,
                    scale: plan.rows.map { OverviewPresentation.geometry($0.total) }.max())
            }
        }
    }

    extension NativeSubscriptionPlan {
        fileprivate func radialRowItems(
            in order: [NativeSubscriptionPlanRow], text: NativeSubscriptionPlanText
        ) -> [NativeRadialPlanItem] {
            let own = Dictionary(uniqueKeysWithValues: rows.map { ($0.id, $0) })
            return order.map { own[$0.id] ?? $0 }.map { row in
                .init(
                    id: row.subscriptionID.rawValue.uuidString, value: OverviewPresentation.geometry(row.total),
                    mark: .initial(String(row.name.prefix(1))), name: row.name,
                    accessibilityLabel: text.subscriptionLabel(row), spoken: text.spokenAmount(row.total))
            }
        }
    }
#endif
