#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The people of a trip, who paid each record, and what each person owes. Settle up records the payments that
    /// the people made between them; it writes no transaction.
    struct NativeTripBalanceSection: View {
        let trip: NativeOverviewTrip
        let present: (NativeTripSheet) -> Void
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @State private var failed = false

        private var sharing: NativeTripSharing { trip.extras.sharing }
        private var balances: [NativeTripCurrencyBalance]? {
            guard let book = ledger.book, let today = NativeFinancialDay.current(referenceDate) else { return nil }
            return try? NativeTripBalance.balances(trip, ledger: book, today: today)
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
                                Text(verbatim: Localizer(locale: locale).money(balance.net[index])).monospacedDigit()
                                    .foregroundStyle(Lumen.secondaryInk)
                            } label: {
                                Text(verbatim: name)
                            }
                        }
                    }
                }
                ForEach(balances.filter { $0.settledShare != nil }, id: \.currency) { balance in
                    NativeTripSettledRow(balance: balance)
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
    }

    /// A sheet of the trip page. The List of the page hosts them: on a Section a modifier applies to its header, rows,
    /// and footer, and the sheet closes itself.
    enum NativeTripSheet: Identifiable, View {
        case converter(source: Currency, target: Currency?)
        case settleUp(NativeOverviewTrip, [NativeTripCurrencyBalance])

        var id: String {
            switch self {
            case .converter: "converter"
            case .settleUp: "settleUp"
            }
        }

        var body: some View {
            switch self {
            case .converter(let source, let target): NativeConverterSheet(source: source, target: target)
            case .settleUp(let trip, let balances): NativeTripSettleUpSheet(trip: trip, balances: balances)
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
        @State private var failed = false

        private var transfers: [NativeTripTransfer] { balances.flatMap(\.transfers) }

        var body: some View {
            NavigationStack {
                List {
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
            return HStack {
                Text(verbatim: "\(members[transfer.from]) → \(members[transfer.recipient])")
                Spacer()
                if hidden {
                    Text.shell("Hidden")
                } else {
                    Text(verbatim: Localizer(locale: locale).money(transfer.amount)).monospacedDigit()
                }
            }
            .accessibilityElement(children: .combine)
        }

        private func confirm() async {
            let sharing = trip.extras.sharing
            guard let day = NativeFinancialDay.from(Date()),
                let next = try? NativeTripSharing(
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
    /// The settled part of what the members owe in one currency, on a 4 pt neutral track with a label-color fill
    /// (DESIGN.md section 8). Hidden mode keeps the empty track and the word only.
    struct NativeTripSettledRow: View {
        let balance: NativeTripCurrencyBalance
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.colorScheme) private var colorScheme

        var body: some View {
            VStack(alignment: .leading, spacing: 6) {
                if hidden {
                    Text.shell("Settled")
                } else {
                    let localizer = Localizer(locale: locale)
                    Text.shell("Settled \(localizer.money(balance.settled)) of \(localizer.money(balance.owed))")
                        .monospacedDigit()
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
