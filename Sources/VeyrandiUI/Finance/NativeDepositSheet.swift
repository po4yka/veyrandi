#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeDepositSheet: View {
        let depositID: EntityID<LedgerEvent>
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dismiss) private var dismiss

        private var deposit: LedgerEvent? {
            ledger.book?.events.first { $0.id == depositID && $0.metadata.state.isActive }
        }

        private func state(of deposit: LedgerEvent) -> NativeDepositState? {
            guard let book = ledger.book else { return nil }
            do {
                return try NativeDeposit.state(of: deposit, in: book)
            } catch {
                NativeFailureLog.record("deposit state", error)
                return nil
            }
        }

        var body: some View {
            NavigationStack {
                LumenList {
                    if let deposit, let state = state(of: deposit) {
                        Section {
                            line("Paid", state.paid, id: "paid")
                            line("Returned", state.returned, id: "returned")
                            line("Retained", state.retained, id: "retained")
                            line("Exposure", state.outstanding, id: "exposure")
                        }
                        if state.outstanding.isPositive {
                            Section {
                                settlementLink(.returned, deposit: deposit, state: state)
                                settlementLink(.retained, deposit: deposit, state: state)
                            }
                        }
                    } else {
                        Text.shell("The original deposit is unavailable.")
                    }
                }
                .navigationTitle(Text.shell("Refundable deposit"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) { dismiss() }
                    }
                }
            }
        }

        private func line(_ title: LocalizedStringKey, _ money: Money, id: String) -> some View {
            LabeledContent {
                if hidden {
                    Text(HeroFigure.parts(for: .hidden(money.currency), locale: locale))
                        .accessibilityLabel(Text.shell("Amounts are hidden"))
                } else {
                    Text(verbatim: Localizer(locale: locale).money(money)).monospacedDigit()
                }
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.deposit.\(id)")
        }

        private func settlementLink(
            _ kind: NativeDepositSettlementKind, deposit: LedgerEvent, state: NativeDepositState
        ) -> some View {
            NavigationLink {
                NativeDepositSettlementForm(
                    kind: kind, deposit: deposit,
                    amount: hidden ? "" : NativeOverviewInputText.number(state.outstanding.amount, locale: locale),
                    date: NativeFinancialDay.display(deposit.dates.financialDate).map { max($0, Date()) } ?? Date())
            } label: {
                Text.shell(kind == .returned ? "Return deposit" : "Retain deposit")
            }
            .accessibilityIdentifier("native.deposit.\(kind == .returned ? "return" : "retain")")
        }
    }

    struct NativeDepositSettlementForm: View {
        let kind: NativeDepositSettlementKind
        let deposit: LedgerEvent
        var replacing: LedgerEvent?
        let amount: String
        let date: Date
        var ownsSheet = false
        @Environment(NativeLedgerSession.self) private var ledger

        var body: some View {
            if let money = deposit.components.first(where: { $0.purpose == .depositExposure })?.amount {
                NativeRecordAmountForm(
                    title: kind == .returned ? "Return deposit" : "Retain deposit",
                    help: kind == .returned
                        ? "This return reduces exposure and is not income."
                        : "No money moves. The retained deposit becomes a cost.",
                    refusal: "Use an amount up to the outstanding deposit and a date on or after it.",
                    currency: money.currency, amount: amount, date: date, ownsSheet: ownsSheet
                ) { value, day, read, instant, id in
                    guard let current = read.ledger.events.first(where: { $0.id == deposit.id }) else {
                        throw DomainValidationError.conflict
                    }
                    let replaced = replacing.flatMap { old in read.ledger.events.first { $0.id == old.id } }
                    return try NativeDeposit.prepare(
                        kind, of: current, amount: value, on: day, book: read.ledger,
                        stamp: (ledger.deviceID, instant), operationID: id, replacing: replaced)
                }
            }
        }
    }
#endif
