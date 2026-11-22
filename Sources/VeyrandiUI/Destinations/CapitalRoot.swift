#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Capital owners use the same accepted ledger and command recovery boundary as accounts.
    struct CapitalRoot: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeOverviewValuationInstant) private var valuationInstant
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.scenePhase) private var scenePhase
        @State private var creating = false
        @State private var investmentRoute: InvestmentRoute?
        @State private var noncashRoute: NativeNoncashRoute?
        @State private var snapshot: NativeOverviewSnapshot?
        @State private var failed = false
        @State private var now = Date()
        @State private var debtTimelines: [EntityID<Debt>: NativeDebtPaymentTimeline] = [:]
        @State private var growth = false
        @State private var addingAccount = false
        @State private var reordering = false
        @State private var snapshotRequest = 0
        @State private var snapshotFailed = false
        private struct InvestmentRoute: Identifiable {
            let id = UUID()
            let input: NativeInvestmentInput
        }

        /// The month of today, with the same query as Overview, so both pages state the same figures.
        private var input: NativeOverviewInput? {
            let day = referenceDate ?? now
            guard let read = ledger.financialRead, let currency = currency?.value?.reportingCurrency,
                let period = OverviewPresentation.month(containing: day),
                let today = NativeFinancialDay.from(day),
                let query = try? NativeOverviewQuery(
                    period: period, today: today,
                    firstWeekday: referenceDate == nil ? (locale.calendar.firstWeekday + 5) % 7 + 1 : 1,
                    reportingCurrency: currency, rates: self.currency?.value?.activeRates ?? [],
                    valuationInstant: valuationInstant ?? now, timeZone: .current)
            else { return nil }
            return .init(read: read, query: query)
        }

        var body: some View {
            NativeAccountList(root: .capital, onRoot: true) {
                NativeCapitalLead(snapshot: snapshot, failed: failed)
            } supplementary: {
                investmentSection
                noncashSection(.asset)
                debtSection
                noncashSection(.liability)
                NativeCapitalSnapshots(snapshot: snapshot, failed: snapshotFailed)
                NativeLifeToolsLink(root: .capital)
            }
            .modifier(
                NativeCapitalSnapshotSaving(snapshot: snapshot, saveRequest: snapshotRequest, failed: $snapshotFailed)
            )
            .rootChrome(for: .capital)
            // After rootChrome, so the toolbar's More menu reads the Capital items.
            .environment(\.capitalMenu, menu)
            .sheet(isPresented: $growth) {
                if let reporting = currency?.value?.reportingCurrency {
                    NativeCapitalGrowthView(start: snapshot?.capital.netWorth, currency: reporting, locale: locale)
                }
            }
            .sheet(isPresented: $addingAccount) {
                NativeSetupView(purpose: .additionalAccount, onAccepted: { addingAccount = false })
            }
            .sheet(isPresented: $reordering) { NativeAccountOrderSheet() }
            .task(id: input) { await reload() }
            // As Overview does: an app that stays open past midnight must not keep the figures of the old day.
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { now = Date() }
            }
            // A price counts from the instant of its observation, so a new record needs a new valuation instant.
            .onChange(of: ledger.financialRead?.basis) { _, _ in now = Date() }
            .sheet(item: $investmentRoute) { route in NativeInvestmentForm(input: route.input, locale: locale) }
            .sheet(item: $noncashRoute) { route in NativeNoncashForm(route: route, locale: locale) }
            .sheet(isPresented: $creating) {
                if let opened = NativeFinancialDay.current(referenceDate) {
                    NativeDebtForm(input: .init(spaceID: ledger.spaceID, opened: opened), locale: locale)
                } else {
                    Text.shell("Unavailable")
                }
            }
        }

        private func reload() async {
            guard let input else { snapshot = nil; return }
            do {
                let calculation = Task.detached(priority: .userInitiated) {
                    try NativeOverviewProjection.calculate(read: input.read, query: input.query)
                }
                let result = try await withTaskCancellationHandler {
                    try await calculation.value
                } onCancel: {
                    calculation.cancel()
                }
                try Task.checkCancellation()
                snapshot = result; failed = false
            } catch {
                if !Task.isCancelled { snapshot = nil; failed = true }
            }
        }

        private func position(_ matching: (NativeOverviewPosition) -> Bool) -> NativeOverviewPosition? {
            guard let capital = snapshot?.capital else { return nil }
            return (capital.assets + capital.liabilities).first(where: matching)
        }

        /// A block is absent while it has no row; More holds the commands that add one.
        @ViewBuilder private func noncashSection(_ direction: NoncashDirection) -> some View {
            let items = (ledger.book?.capital.noncash ?? []).filter { $0.definition.direction == direction }
            if !items.isEmpty { noncashBlock(direction, items: items) }
        }

        private func noncashBlock(_ direction: NoncashDirection, items: [NoncashPosition]) -> some View {
            Section {
                ForEach(items, id: \.id) { item in
                    NavigationLink(
                        value: ShellRoute.noncash(
                            root: .capital, spaceID: ledger.spaceID.rawValue, positionID: item.id.rawValue)
                    ) {
                        let value = position { $0.noncashID == item.id }
                        NativePositionRow(
                            name: hidden ? Localizer(locale: locale)("Account") : item.definition.name,
                            amount: value?.amount, isEstimated: value?.isEstimated ?? false,
                            showsShare: direction == .asset, percent: value?.compactPercent,
                            caption: item.archivedOn == nil ? nil : Localizer(locale: locale)("Archived"))
                    }
                    .accessibilityIdentifier("native.noncash.row.\(item.id.rawValue.uuidString)")
                }
            } header: {
                Text.shell(direction == .asset ? "Other assets" : "Other liabilities")
                    .foregroundStyle(Lumen.secondaryInk)
            }
        }

        @ViewBuilder private var debtSection: some View {
            if ledger.book?.capital.debts.isEmpty == false { debtBlock }
        }

        private var debtBlock: some View {
            Section {
                ForEach(ledger.book?.capital.debts ?? [], id: \.debt.id) { plan in
                    NavigationLink(
                        value: ShellRoute.debt(
                            root: .capital, spaceID: ledger.spaceID.rawValue, debtID: plan.debt.id.rawValue)
                    ) {
                        let value = position { $0.debtID == plan.debt.id }
                        NativePositionRow(
                            name: hidden ? Localizer(locale: locale)("Debt") : plan.debt.definition.name,
                            amount: value?.amount, isEstimated: value?.isEstimated ?? false,
                            caption: debtTimelines[plan.debt.id].flatMap(nextPayment))
                    }
                    .accessibilityIdentifier("native.debt.row.\(plan.debt.id.rawValue.uuidString)")
                }
            } header: {
                Text.shell("Debts").foregroundStyle(Lumen.secondaryInk)
            }
            .task(id: debtTimelineKey) { debtTimelines = currentDebtTimelines }
        }

        /// The schedules run once per accepted read and day, not once per render.
        private var debtTimelineKey: String {
            let day = NativeFinancialDay.current(referenceDate)
            return "\(String(describing: ledger.financialRead?.basis)) \(String(describing: day))"
        }
        private var currentDebtTimelines: [EntityID<Debt>: NativeDebtPaymentTimeline] {
            guard let read = ledger.financialRead, let today = NativeFinancialDay.current(referenceDate) else {
                return [:]
            }
            var result: [EntityID<Debt>: NativeDebtPaymentTimeline] = [:]
            for plan in ledger.book?.capital.debts ?? [] {
                result[plan.debt.id] = try? NativeDebtPaymentTimeline.evaluate(plan, read: read, cutoff: today)
            }
            return result
        }

        /// "Next €250.00 on 9 Nov · 5 payments left". Hidden mode drops the amount; the count shows only when the
        /// minimum payments clear the debt.
        private func nextPayment(_ timeline: NativeDebtPaymentTimeline) -> String? {
            guard let step = timeline.steps.first, let day = NativeFinancialDay.display(step.date) else { return nil }
            let date = day.formatted(.dateTime.day().month(.abbreviated).locale(locale))
            let text = Localizer(locale: locale)
            let count = timeline.steps.count
            switch (hidden, timeline.clears) {
            case (false, true): return text("Next \(text.money(step.amount)) on \(date) · \(count) payments left")
            case (false, false): return text("Next \(text.money(step.amount)) on \(date)")
            case (true, true): return text("Next payment on \(date) · \(count) payments left")
            case (true, false): return text("Next payment on \(date)")
            }
        }

        @ViewBuilder private var investmentSection: some View {
            if ledger.book?.capital.holdings.isEmpty == false { investmentBlock }
        }

    }

    extension CapitalRoot {
        private var investmentBlock: some View {
            Section {
                ForEach(ledger.book?.capital.holdings ?? [], id: \.position.id) { holding in
                    NavigationLink(
                        value: ShellRoute.investment(
                            root: .capital, spaceID: ledger.spaceID.rawValue, positionID: holding.position.id.rawValue)
                    ) {
                        let value = position { $0.holdingID == holding.position.id }
                        NativePositionRow(
                            name: hidden
                                ? Localizer(locale: locale)("Investment holding")
                                : ledger.book?.capital.assets.first { $0.asset.id == holding.position.asset.id }?
                                    .asset.definition.name
                                    ?? Localizer(locale: locale)("Unavailable"),
                            amount: value?.amount, isEstimated: value?.isEstimated ?? false, showsShare: true,
                            percent: value?.compactPercent)
                    }
                    .accessibilityIdentifier("native.investment.row.\(holding.position.id.rawValue.uuidString)")
                }
                if ledger.book?.capital.holdings.isEmpty == false {
                    NavigationLink(value: ShellRoute.portfolio(root: .capital, spaceID: ledger.spaceID.rawValue)) {
                        Text.shell("Portfolio review")
                    }
                    .accessibilityIdentifier("native.portfolio.open")
                }
            } header: {
                Text.shell("Investments").foregroundStyle(Lumen.secondaryInk)
            }
        }
    }
    extension CapitalRoot {
        /// The Capital items of More. Each opens its form on Capital.
        fileprivate var menu: NativeCapitalMenu {
            NativeCapitalMenu(
                canCreate: ledger.financialRead != nil,
                canSaveSnapshot: snapshot != nil && !ledger.isSaving && !ledger.isLoading,
                canReorder: (ledger.book?.accounts.count ?? 0) > 1,
                investment: {
                    if let read = ledger.financialRead, let cutoff = NativeFinancialDay.current(referenceDate) {
                        investmentRoute = .init(input: .init(spaceID: read.basis.spaceID, cutoff: cutoff))
                    }
                },
                noncash: { direction in
                    guard let cutoff = NativeFinancialDay.current(referenceDate) else { return }
                    noncashRoute = .init(
                        input: .init(spaceID: ledger.spaceID, cutoff: cutoff, direction: direction), addsValue: true)
                },
                debt: { creating = true },
                snapshot: { snapshotRequest += 1 },
                growth: { if currency?.value?.reportingCurrency != nil { growth = true } },
                addAccount: { addingAccount = true },
                reorder: { reordering = true })
        }
    }
#endif
