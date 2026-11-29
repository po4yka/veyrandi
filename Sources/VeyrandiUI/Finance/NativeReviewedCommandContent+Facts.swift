#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension NativeReviewedCommandContent {
        @ViewBuilder func investmentHolding(_ value: InvestmentHoldingPlan) -> some View {
            LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else {
                    Text(
                        verbatim: value.position.basis.quantity.decimalValue.formatted(
                            .number.locale(locale).precision(.fractionLength(0...38))))
                }
            } label: {
                Text.shell("Position quantity")
            }
            LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else {
                    Text(verbatim: Localizer(locale: locale).ownershipPercent(value.position.basis.ownership))
                }
            } label: {
                Text.shell("Ownership")
            }
            if let cost = value.position.basis.cost { capitalMoney(cost) } else { Text.shell("Unknown cost basis") }
            Text(verbatim: value.costCurrency.code)
            date(value.position.basis.asOf)
        }

        @ViewBuilder func fundingUse(_ use: FundingUse, cutoff: FinancialDate) -> some View {
            money(use.money)
            date(cutoff)
            switch use.kind {
            case .consumed(let component):
                Text.shell("Consumed funding")
                if let event = ledger.book?.events.first(where: { $0.components.contains { $0.id == component.id } }
                ) {
                    NativeTransactionRow(event: event)
                }
            case .released: Text.shell("Release funding")
            case .reassigned: Text.shell("Reassign funding")
            }
        }

        @ViewBuilder func event(_ value: LedgerEvent) -> some View {
            NativeTransactionRow(event: value)
            ForEach(value.movements, id: \.id) { movement in
                source(.accountUnit(movement.accountUnit))
                money(movement.amount)
            }
            if !hidden {
                Text.shell(
                    value.content.annotations.excludedFromReports
                        ? "Excluded from reports" : "Included in reports")
            }
        }

        func money(_ value: Money) -> some View {
            Group {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else {
                    Text(verbatim: Localizer(locale: locale).money(value)).monospacedDigit()
                }
            }
        }

        @ViewBuilder func date(_ value: FinancialDate) -> some View {
            if let date = NativeFinancialDay.display(value) {
                Text(date, format: .dateTime.year().month().day())
            }
        }

        func account(_ reference: ScopedReference<AccountUnit>) -> Account? {
            guard let unit = ledger.book?.units.first(where: { $0.id == reference.id }) else { return nil }
            return ledger.book?.accounts.first { $0.id == unit.account.id }
        }

        @ViewBuilder func source(_ value: FundingSource) -> some View {
            switch value {
            case .pool: Text.shell("Unassigned pool")
            case .accountUnit(let reference):
                if let account = account(reference) { name(account.name) }
                if let unit = ledger.book?.units.first(where: { $0.id == reference.id }) {
                    Text(verbatim: unit.currency.code)
                }
            }
        }
    }
#endif
