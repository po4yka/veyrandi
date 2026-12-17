#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct CapitalRoot: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Figures private var figures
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
        @State private var now: Date
        @State private var debtTimelines: [EntityID<Debt>: NativeDebtPaymentTimeline] = [:]
        @State private var growth = false
        @State private var addingAccount = false
        @State private var reordering = false
        @State private var snapshotRequest = 0
        @State private var snapshotFailed = false

        init(now: Date) { _now = State(initialValue: now) }

        private struct InvestmentRoute: Identifiable {
            let id = UUID()
            let input: NativeInvestmentInput
        }

        private var input: NativeOverviewInput? {
            let day = referenceDate ?? now
            guard let read = ledger.financialRead, let currency = currency?.value?.reportingCurrency,
                let period = OverviewPresentation.month(containing: day),
                let today = NativeFinancialDay.from(day)
            else { return nil }
            do {
                let query = try NativeOverviewQuery(
                    period: period, today: today,
                    firstWeekday: referenceDate == nil ? (locale.calendar.firstWeekday + 5) % 7 + 1 : 1,
                    reportingCurrency: currency, rates: self.currency?.value?.activeRates ?? [],
                    valuationInstant: valuationInstant ?? now, timeZone: .current)
                return .init(read: read, query: query)
            } catch {
                return nil
            }
        }

        var body: some View {
            ScrollViewReader { proxy in
                NativeAccountList(root: .capital, onRoot: true) {
                    NativeCapitalLead(
                        snapshot: snapshot, failed: failed,
                        showList: NativeCapitalSnapshots.saved(in: ledger.book).first.map { first in
                            { proxy.scrollTo(first.id, anchor: .top) }
                        })
                } supplementary: {
                    investmentSection
                    noncashSection(.asset)
                    debtSection
                    noncashSection(.liability)
                    NativeCapitalSnapshots(snapshot: snapshot, failed: snapshotFailed)
                    Section { NativeLifeToolsLink(root: .capital) }
                }
            }
            .modifier(
                NativeCapitalSnapshotSaving(snapshot: snapshot, saveRequest: snapshotRequest, failed: $snapshotFailed)
            )
            .rootChrome(
                for: .capital,
                mood: LumenHemLight.mood(
                    net: hidden ? nil : snapshot?.capital.netWorth?.amount.doubleApproximation
                )
            )
            .environment(\.capitalMenu, menu)
            .sheet(isPresented: $growth) {
                if let reporting = currency?.value?.reportingCurrency {
                    NativeCapitalGrowthView(
                        start: hidden ? nil : snapshot?.capital.netWorth, currency: reporting, locale: locale)
                }
            }
            .sheet(isPresented: $addingAccount) {
                NativeSetupView(purpose: .additionalAccount, now: ledger.now(), onAccepted: { addingAccount = false })
            }
            .sheet(isPresented: $reordering) { NativeAccountOrderSheet() }
            .task(id: input) { await reload() }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { now = ledger.now() }
            }
            .onChange(of: ledger.financialRead?.basis) { _, _ in now = ledger.now() }
            .sheet(item: $investmentRoute) { route in NativeInvestmentForm(input: route.input, locale: locale) }
            .sheet(item: $noncashRoute) { route in NativeNoncashForm(route: route, locale: locale) }
            .sheet(isPresented: $creating) {
                if let opened = ledger.financialDay(referenceDate) {
                    NativeDebtForm(
                        input: .init(spaceID: ledger.spaceID, opened: opened), locale: locale, now: ledger.now())
                } else {
                    Text.shell("Unavailable")
                }
            }
        }

        private func reload() async {
            guard let input else { snapshot = nil; return }
            do {
                let result = try await offMainActor {
                    try NativeOverviewProjection.calculate(read: input.read, query: input.query)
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
                            caption: debtTimelines[plan.debt.id].flatMap(nextPayment),
                            time: value?.amount.flatMap {
                                figures.text(
                                    $0, on: snapshot?.capital.asOf, as: .level, estimated: value?.isEstimated ?? false)
                            })
                    }
                    .accessibilityIdentifier("native.debt.row.\(plan.debt.id.rawValue.uuidString)")
                }
            } header: {
                Text.shell("Debts").foregroundStyle(Lumen.secondaryInk)
            }
            .task(id: debtTimelineKey) { debtTimelines = currentDebtTimelines }
        }

        private var debtTimelineKey: String {
            let day = ledger.financialDay(referenceDate)
            return "\(String(describing: ledger.financialRead?.basis)) \(String(describing: day))"
        }
        private var currentDebtTimelines: [EntityID<Debt>: NativeDebtPaymentTimeline] {
            guard let read = ledger.financialRead, let today = ledger.financialDay(referenceDate) else {
                return [:]
            }
            var result: [EntityID<Debt>: NativeDebtPaymentTimeline] = [:]
            for plan in ledger.book?.capital.debts ?? [] {
                do {
                    result[plan.debt.id] = try NativeDebtPaymentTimeline.evaluate(plan, read: read, cutoff: today)
                } catch {
                    result[plan.debt.id] = nil
                }
            }
            return result
        }

        private func nextPayment(_ timeline: NativeDebtPaymentTimeline) -> String? {
            guard let step = timeline.steps.first, let day = NativeFinancialDay.display(step.date) else { return nil }
            let date = day.formatted(.dateTime.day().month(.abbreviated).locale(locale))
            let text = Localizer(locale: locale)
            let count = timeline.steps.count
            let amount =
                figures.text(step.amount, on: ledger.financialDay(referenceDate), as: .cost, estimated: false)?.shown
                ?? text.money(step.amount)
            switch (hidden, timeline.clears) {
            case (false, true): return text("Next \(amount) on \(date) · \(count) payments left")
            case (false, false): return text("Next \(amount) on \(date)")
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
        fileprivate var menu: NativeCapitalMenu {
            NativeCapitalMenu(
                canCreate: ledger.financialRead != nil,
                canSaveSnapshot: snapshot != nil && !ledger.isSaving && !ledger.isLoading,
                canReorder: (ledger.book?.accounts.count ?? 0) > 1,
                investment: {
                    if let read = ledger.financialRead, let cutoff = ledger.financialDay(referenceDate) {
                        investmentRoute = .init(input: .init(spaceID: read.basis.spaceID, cutoff: cutoff))
                    }
                },
                noncash: { direction in
                    guard let cutoff = ledger.financialDay(referenceDate) else { return }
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
