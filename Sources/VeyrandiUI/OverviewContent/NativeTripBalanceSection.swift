#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeTripBalanceSection: View {
        let trip: NativeOverviewTrip
        let present: (NativeTripSheet) -> Void
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Figures private var figures
        @State private var failed = false

        private var sharing: NativeTripSharing { trip.extras.sharing }
        private var balances: [NativeTripCurrencyBalance]? {
            guard let book = ledger.book, let today = ledger.financialDay(referenceDate) else { return nil }
            return NativeTripBalance.balancesIfAvailable(trip, ledger: book, today: today)
        }

        var body: some View {
            Section {
                NavigationLink {
                    NativeTripMembersEditor(tripID: trip.id)
                } label: {
                    LabeledContent {
                        Text(verbatim: "\(max(sharing.members.count, 1))").foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("People")
                    }
                }
                .accessibilityIdentifier("native.overview.trip.people")
                if sharing.isShared { shared }
                if failed { Text.shell("The change could not be saved. Try again.") }
            } header: {
                Text.shell("Shared balance").foregroundStyle(Lumen.secondaryInk)
            } footer: {
                Text.shell("Each record is split equally among the people. Settle up changes no account.")
                    .foregroundStyle(Lumen.secondaryInk)
            }
        }

        @ViewBuilder private var shared: some View {
            NavigationLink {
                NativeTripPayersEditor(tripID: trip.id)
            } label: {
                Text.shell("Who paid")
            }
            .accessibilityIdentifier("native.overview.trip.payers")
            if let balances {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else {
                    ForEach(balances, id: \.currency) { balance in
                        ForEach(Array(sharing.members.enumerated()), id: \.offset) { index, name in
                            LabeledContent {
                                net(balance.net[index], inTime: balances.count == 1)
                                    .accessibilityIdentifier("native.overview.trip.net.\(index)")
                            } label: {
                                Text(verbatim: name)
                            }
                        }
                    }
                }
                ForEach(balances.filter { $0.settledShare != nil }, id: \.currency) { balance in
                    NativeTripSettledRow(
                        balance: balance, inTime: balances.count == 1, today: ledger.financialDay(referenceDate))
                }
                if balances.allSatisfy(\.isSettled) {
                    Text.shell("Everyone is settled up").accessibilityIdentifier("native.overview.trip.settled")
                } else {
                    Button {
                        present(.settleUp(trip, balances))
                    } label: {
                        Text.shell("Settle up")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.overview.trip.settleUp").nativeWriteControl()
                }
            } else {
                Text.shell("Linked record costs are incomplete.")
            }
        }

        private func net(_ money: Money, inTime: Bool) -> some View {
            let time =
                inTime ? figures.text(money, on: ledger.financialDay(referenceDate), as: .level, estimated: false) : nil
            return Text(verbatim: time?.shown ?? Localizer(locale: locale).money(money)).monospacedDigit()
                .foregroundStyle(Lumen.secondaryInk)
                .accessibilityLabel(Text(verbatim: time?.spoken ?? Localizer(locale: locale).money(money)))
        }
    }

    enum NativeTripSheet: Identifiable, View {
        case converter(source: Currency, target: Currency?)
        case settleUp(NativeOverviewTrip, [NativeTripCurrencyBalance])
        case largeExpense(NativeOverviewTrip, NativeTripLargeExpense, estimated: Bool)

        var id: String {
            switch self {
            case .converter: "converter"
            case .settleUp: "settleUp"
            case .largeExpense: "largeExpense"
            }
        }

        var body: some View {
            switch self {
            case .converter(let source, let target): NativeConverterSheet(source: source, target: target)
            case .settleUp(let trip, let balances): NativeTripSettleUpSheet(trip: trip, balances: balances)
            case .largeExpense(let trip, let expense, let estimated):
                NativeTripLargeExpenseSheet(trip: trip, expense: expense, estimated: estimated)
            }
        }
    }

    struct NativeTripSettleUpSheet: View {
        let trip: NativeOverviewTrip
        let balances: [NativeTripCurrencyBalance]
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dismiss) private var dismiss
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Figures private var figures
        @State private var failed = false

        private var transfers: [NativeTripTransfer] { balances.flatMap(\.transfers) }

        var body: some View {
            NavigationStack {
                LumenList {
                    Section {
                        ForEach(Array(transfers.enumerated()), id: \.offset) { _, transfer in
                            row(transfer)
                        }
                    } footer: {
                        Text.shell("Confirm after the people pay. No transaction is added.")
                    }
                    if failed { Text.shell("The change could not be saved. Try again.") }
                }
                .navigationTitle(Text.shell("Settle up"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Cancel")
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            Task { await confirm() }
                        } label: {
                            Text.shell("Confirm")
                        }
                        .disabled(content?.isSaving != false || transfers.isEmpty)
                        .accessibilityIdentifier("native.overview.trip.settleUp.confirm")
                    }
                }
            }
        }

        private func row(_ transfer: NativeTripTransfer) -> some View {
            let members = trip.extras.sharing.members
            let (payer, recipient) = (members[transfer.from], members[transfer.recipient])
            let localizer = Localizer(locale: locale)
            return HStack {
                Text(verbatim: [payer, recipient].joinedByArrow(in: locale))
                    .accessibilityLabel(
                        Text(
                            verbatim: [localizer("Payer"), payer, localizer("Recipient"), recipient]
                                .joined(separator: ", ")))
                Spacer()
                if hidden {
                    Text.shell("Amount hidden")
                } else if let time = figures.text(
                    transfer.amount, on: ledger.financialDay(referenceDate), as: .cost, estimated: false)
                {
                    Text(verbatim: time.shown).monospacedDigit().accessibilityLabel(Text(verbatim: time.spoken))
                } else {
                    Text(verbatim: localizer.money(transfer.amount)).monospacedDigit()
                }
            }
            .accessibilityElement(children: .combine)
        }

        private func confirm() async {
            let sharing = trip.extras.sharing
            guard let day = NativeFinancialDay.from(ledger.now()),
                let next = NativeTripSharing.ifValid(
                    members: sharing.members, payers: sharing.payers,
                    settlements: sharing.settlements + [.init(day: day, transfers: transfers)])
            else { failed = true; return }
            let extras = NativeTripExtras(
                travelCurrency: trip.extras.travelCurrency, sharing: next, categoryPlan: trip.extras.categoryPlan)
            if await NativeTripExtrasWriter(content: content, read: ledger.financialRead).save(trip, extras: extras) {
                dismiss()
            } else {
                failed = true
            }
        }
    }
    struct NativeTripSettledRow: View {
        let balance: NativeTripCurrencyBalance
        let inTime: Bool
        let today: FinancialDate?
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.colorScheme) private var colorScheme
        @Figures private var figures

        private var amounts: [(shown: String, spoken: String)] {
            let localizer = Localizer(locale: locale)
            let money = [balance.settled, balance.owed]
            guard inTime, let today,
                let times = figures.texts(money.map { FigureEntry($0, on: today, as: .cost, estimated: false) })
            else { return money.map { (localizer.money($0), localizer.money($0)) } }
            return times
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 6) {
                if hidden {
                    Text.shell("Settled")
                } else {
                    let amounts = amounts
                    Text.shell("Settled \(amounts[0].shown) of \(amounts[1].shown)")
                        .monospacedDigit()
                        .accessibilityLabel(Text.shell("Settled \(amounts[0].spoken) of \(amounts[1].spoken)"))
                }
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Lumen.track(.primary, in: colorScheme))
                        if !hidden, let share = balance.settledShare, share > 0 {
                            Capsule().fill(.primary).frame(width: max(4, geometry.size.width * share))
                        }
                    }
                }
                .frame(height: 4)
                .accessibilityHidden(true)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.overview.trip.settledRow.\(balance.currency.code)")
        }
    }
#endif
