#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeInvestmentOpeningFacts: View {
        let value: NativeInvestmentOpeningPrepared
        let originalAccount: Account?
        let locale: Locale
        let spaceName: String?
        @Environment(\.amountsHidden) private var hidden
        var body: some View {
            Section {
                Text(
                    verbatim: hidden
                        ? Localizer(locale: locale)("Investment holding") : value.asset.asset.definition.name)
                LabeledContent {
                    Text(
                        verbatim: hidden
                            ? Localizer(locale: locale)("Amounts are hidden")
                            : spaceName ?? Localizer(locale: locale)("Unavailable")
                    ).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Space")
                }
                LabeledContent {
                    Text(
                        verbatim: hidden
                            ? Localizer(locale: locale)("Amounts are hidden")
                            : value.asset.asset.definition.unitName
                    ).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Quantity unit")
                }
                Text.shell("This changes opening facts. It does not record a trade.").font(Font.allo(.footnote))
            }
            Section {
                facts(
                    value.review.source.position.basis, currency: value.review.source.costCurrency,
                    account: originalAccount, prefix: "native.investment.opening.original")
            } header: {
                Text.shell("Original opening")
            }
            Section {
                facts(
                    value.review.opening, currency: value.review.costCurrency, account: value.account,
                    prefix: "native.investment.opening.corrected")
                Text.shell("Saving a holding does not change account cash.").font(Font.allo(.footnote))
            } header: {
                Text.shell("Corrected opening")
            }
        }
        private func facts(_ basis: PositionBasis, currency: Currency, account: Account?, prefix: String) -> some View {
            Group {
                number("Position quantity", basis.quantity, id: prefix + ".quantity")
                LabeledContent {
                    if hidden {
                        Text.shell("Amounts are hidden")
                    } else {
                        Text(verbatim: Localizer(locale: locale).ownershipPercent(basis.ownership))
                    }
                } label: {
                    Text.shell("Ownership")
                }
                .accessibilityElement(children: .combine).accessibilityIdentifier(prefix + ".ownership")
                LabeledContent {
                    Text(verbatim: currency.code).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Cost currency")
                }
                LabeledContent {
                    if hidden {
                        Text.shell("Amounts are hidden")
                    } else if let cost = basis.cost {
                        Text(verbatim: Localizer(locale: locale).capitalAmount(cost))
                    } else {
                        Text.shell("Unknown cost basis")
                    }
                } label: {
                    Text.shell("Full position cost basis").fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine).accessibilityIdentifier(prefix + ".cost")
                context(basis, account: account, prefix: prefix)
            }
        }
        private func context(_ basis: PositionBasis, account: Account?, prefix: String) -> some View {
            Group {
                LabeledContent {
                    if let date = NativeFinancialDay.display(basis.asOf) { Text(date, style: .date) }
                } label: {
                    Text.shell("Position date")
                }
                .accessibilityElement(children: .combine).accessibilityIdentifier(prefix + ".date")
                LabeledContent {
                    policy(basis.costPolicy)
                } label: {
                    Text.shell("Cost policy")
                }
                .accessibilityElement(children: .combine).accessibilityIdentifier(prefix + ".policy")
                LabeledContent {
                    if hidden {
                        Text.shell("Account")
                    } else if let account {
                        Text(verbatim: account.name)
                    } else {
                        Text.shell("Not linked to an account")
                    }
                } label: {
                    Text.shell("Account")
                }
                .accessibilityElement(children: .combine).accessibilityIdentifier(prefix + ".account")
            }
        }
        private func number(_ title: LocalizedStringKey, _ amount: ExactDecimal, id: String) -> some View {
            LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else {
                    Text(
                        verbatim: amount.decimalValue.formatted(
                            .number.locale(locale).precision(.fractionLength(0...38))))
                }
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier(id)
        }
        @ViewBuilder private func policy(_ policy: CostBasisPolicy) -> some View {
            switch policy {
            case .fifo: Text.shell("FIFO")
            case .average: Text.shell("Average cost")
            case .selectedLots: Text.shell("Selected lots")
            }
        }
    }
#endif
