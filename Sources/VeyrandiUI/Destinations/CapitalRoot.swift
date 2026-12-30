#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct CapitalRoot: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Figures private var figures
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @State private var creating = false
        @State private var investmentRoute: InvestmentRoute?
        @State private var noncashRoute: NativeNoncashRoute?
        @State private var snapshot: NativeOverviewSnapshot?
        @State private var failed = false
        @State private var debtTimelines: [EntityID<Debt>: NativeDebtPaymentTimeline] = [:]
        @State private var growth = false
        @State private var addingAccount = false
        @State private var reordering = false
        @State private var snapshotRequest = 0
        @State private var snapshotFailed = false
        @State private var past: FinancialDate?

        private struct InvestmentRoute: Identifiable {
            let id = UUID()
            let input: NativeInvestmentInput
        }

        var body: some View {
            NativeAccountList(past: pastPoint?.date) {
                NativeCapitalLead(
                    snapshot: snapshot, failed: failed, past: $past,
                    showList: NativeCapitalSnapshots.saved(in: ledger.book).isEmpty
                        ? nil : { shell.open(.capitalSnapshots(spaceID: ledger.spaceID.rawValue)) })
            } supplementary: {
                investmentSection
                noncashSection
                debtSection
                NativeCapitalSnapshots(snapshot: snapshot, failed: snapshotFailed)
            }
            .modifier(
                NativeCapitalSnapshotSaving(snapshot: snapshot, saveRequest: snapshotRequest, failed: $snapshotFailed)
            )
            .rootChrome(for: .capital)
            .environment(\.capitalMenu, pastPoint == nil ? menu : nil)
            .sheet(isPresented: $growth) {
                if let reporting = currency?.value?.reportingCurrency {
                    NativeCapitalGrowthView(
                        start: hidden ? nil : snapshot?.capital.netWorth, currency: reporting, locale: locale)
                }
            }
            .sheet(isPresented: $addingAccount) {
                NativeSetupView(now: ledger.now()) { addingAccount = false }
            }
            .sheet(isPresented: $reordering) { NativeAccountOrderSheet() }
            .modifier(NativeCapitalReading(now: ledger.now(), snapshot: $snapshot, failed: $failed))
            .sheet(item: $investmentRoute) { route in NativeInvestmentForm(input: route.input, locale: locale) }
            .sheet(item: $noncashRoute) { route in NativeNoncashForm(route: route, locale: locale) }
            .sheet(isPresented: $creating) {
                if let opened = ledger.financialDay(referenceDate) {
                    NativeDebtForm(
                        input: .init(
                            spaceID: ledger.spaceID, opened: opened, currency: currency?.value?.reportingCurrency),
                        locale: locale, now: ledger.now())
                } else {
                    Text.shell("Unavailable")
                }
            }
        }

        private var pastPoint: NativeOverviewCapitalPoint? {
            past.flatMap { date in snapshot?.capital.monthly.first { $0.date == date } }
        }

        private func position(_ matching: (NativeOverviewPosition) -> Bool) -> NativeOverviewPosition? {
            if let pastPoint { return pastPoint.positions?.first(where: matching) }
            guard let capital = snapshot?.capital else { return nil }
            return (capital.assets + capital.liabilities).first(where: matching)
        }

        private func missing(_ value: NativeOverviewPosition?) -> String? {
            guard let pastPoint, !hidden, let value, value.amount == nil,
                let day = NativeFinancialDay.display(pastPoint.date)
            else {
                return nil
            }
            let date = day.formatted(.dateTime.day().month(.abbreviated).shown(in: locale))
            return Localizer(locale: locale)("No value on \(date)")
        }

        @ViewBuilder private func link<Label: View>(_ route: ShellRoute, @ViewBuilder label: () -> Label)
            -> some View
        {
            if pastPoint == nil {
                NavigationLink(value: route, label: label)
            } else {
                label().frame(minHeight: 44)
            }
        }

        @ViewBuilder private var noncashSection: some View {
            let items = ledger.book?.capital.noncash ?? []
            if !items.isEmpty { noncashBlock(items) }
        }

        private func noncashBlock(_ items: [NoncashPosition]) -> some View {
            Section {
                ForEach(items, id: \.id) { item in
                    link(
                        ShellRoute.noncash(
                            root: .capital, spaceID: ledger.spaceID.rawValue, positionID: item.id.rawValue)
                    ) {
                        let value = position { $0.noncashID == item.id }
                        NativePositionRow(
                            name: NativeNameMask.name(item.definition.name, hidden: hidden),
                            amount: value?.amount, isEstimated: value?.isEstimated ?? false,
                            showsShare: true, percent: value?.compactPercent,
                            caption: missing(value)
                                ?? (item.archivedOn == nil ? nil : Localizer(locale: locale)("Archived")))
                    }
                    .accessibilityIdentifier("native.noncash.row.\(item.id.rawValue.uuidString)")
                }
            } header: {
                Text.shell("Other assets").foregroundStyle(Lumen.secondaryInk)
            }
        }

        @ViewBuilder private var debtSection: some View {
            if ledger.book?.capital.debts.isEmpty == false { debtBlock }
        }

        private var debtBlock: some View {
            Section {
                ForEach(ledger.book?.capital.debts ?? [], id: \.debt.id) { plan in
                    link(
                        ShellRoute.debt(
                            root: .capital, spaceID: ledger.spaceID.rawValue, debtID: plan.debt.id.rawValue)
                    ) {
                        let value = position { $0.debtID == plan.debt.id }
                        NativePositionRow(
                            name: NativeNameMask.name(plan.debt.definition.name, hidden: hidden),
                            amount: value?.amount, isEstimated: value?.isEstimated ?? false,
                            caption: pastPoint == nil
                                ? debtTimelines[plan.debt.id].flatMap(nextPayment) : missing(value),
                            time: value?.amount.flatMap {
                                figures.text(
                                    $0, on: pastPoint?.date ?? snapshot?.capital.asOf, as: .level,
                                    estimated: value?.isEstimated ?? false)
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
            let date = day.formatted(.dateTime.day().month(.abbreviated).shown(in: locale))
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
                    link(
                        ShellRoute.investment(
                            root: .capital, spaceID: ledger.spaceID.rawValue, positionID: holding.position.id.rawValue)
                    ) {
                        let value = position { $0.holdingID == holding.position.id }
                        NativePositionRow(
                            name: ledger.book?.capital.assets.first { $0.asset.id == holding.position.asset.id }
                                .map { NativeNameMask.name($0.asset.definition.name, hidden: hidden) }
                                ?? Localizer(locale: locale)("Unavailable"),
                            amount: value?.amount, isEstimated: value?.isEstimated ?? false, showsShare: true,
                            percent: value?.compactPercent, caption: missing(value))
                    }
                    .accessibilityIdentifier("native.investment.row.\(holding.position.id.rawValue.uuidString)")
                }
                if ledger.book?.capital.holdings.isEmpty == false, pastPoint == nil {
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
                        investmentRoute = .init(
                            input: .init(
                                spaceID: read.basis.spaceID, cutoff: cutoff,
                                currency: currency?.value?.reportingCurrency,
                                unitName: Localizer(locale: locale)("units")))
                    }
                },
                asset: {
                    guard let cutoff = ledger.financialDay(referenceDate) else { return }
                    noncashRoute = .init(
                        input: .init(spaceID: ledger.spaceID, cutoff: cutoff), addsValue: true)
                },
                debt: { creating = true },
                snapshot: { snapshotRequest += 1 },
                growth: { if currency?.value?.reportingCurrency != nil { growth = true } },
                addAccount: { addingAccount = true },
                reorder: { reordering = true })
        }
    }
#endif
