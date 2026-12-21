#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    extension NativeInvestmentOpeningForm {
        var fields: some View {
            Section {
                identity
                Picker(selection: currency) {
                    NativeCurrencyOptions(identifier: "native.investment.opening.currency")
                } label: {
                    Text.shell("Cost currency")
                }
                .accessibilityIdentifier("native.investment.opening.currency")
                field("Position quantity", text: $quantityText, id: "native.investment.opening.quantity")
                field("Ownership percent", text: $ownershipText, id: "native.investment.opening.ownership")
                Toggle(isOn: $knownCost) { Text.shell("Cost basis is known") }
                    .accessibilityIdentifier("native.investment.opening.knownCost")
                if knownCost {
                    field("Full position cost basis", text: $costText, id: "native.investment.opening.cost")
                }
                DatePicker(selection: openingDate, displayedComponents: .date) { Text.shell("Position date") }
                    .accessibilityIdentifier("native.investment.opening.date")
                Text.shell("Trades must be after the position date.").font(Font.allo(.footnote))
                Picker(selection: $input.costPolicy) {
                    Text.shell("FIFO").tag(CostBasisPolicy.fifo)
                    Text.shell("Average cost").tag(CostBasisPolicy.average)
                    Text.shell("Selected lots").tag(CostBasisPolicy.selectedLots)
                } label: {
                    Text.shell("Cost policy")
                }
                .accessibilityIdentifier("native.investment.opening.policy")
                Picker(selection: account) {
                    Text.shell("Not linked to an account").tag(Optional<String>.none)
                    ForEach(accounts, id: \.id) { account in
                        Text(verbatim: NativeNameMask.name(account.name, hidden: hidden))
                            .tag(Optional(account.id.rawValue.uuidString))
                    }
                } label: {
                    Text.shell("Account")
                }
                .accessibilityIdentifier("native.investment.opening.account")
                Text.shell("This changes opening facts. It does not record a trade.").font(Font.allo(.footnote))
            }
            .disabled(busy)
        }
        private var identity: some View {
            Group {
                Text(
                    verbatim: hidden
                        ? Localizer(locale: locale)("Investment holding") : asset.asset.definition.name)
                LabeledContent {
                    Text(
                        verbatim: hidden
                            ? Localizer(locale: locale)("Amounts are hidden") : asset.asset.definition.unitName
                    ).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Quantity unit")
                }

            }
        }
        private var accounts: [Account] {
            guard let book = ledger.book, book.spaceID == input.source.position.metadata.spaceID else { return [] }
            return book.accounts.filter { $0.metadata.state.isActive }
        }
        private var account: Binding<String?> {
            .init(
                get: { input.account?.id.rawValue.uuidString },
                set: { value in
                    guard let value else { input.account = nil; return }
                    input.account = accounts.first { $0.id.rawValue.uuidString == value }.map {
                        .init(spaceID: input.source.position.metadata.spaceID, id: $0.id)
                    }
                })
        }
        private var currency: Binding<String?> {
            .init(
                get: { input.currency.code },
                set: { value in
                    if let value, let currency = Currency(supportedCode: value) { input.currency = currency }
                })
        }
        private var openingDate: Binding<Date> {
            .init(
                get: { NativeFinancialDay.display(input.date) ?? ledger.now() },
                set: {
                    if let day = NativeFinancialDay.from($0) { input.date = day }
                })
        }
        private func field(_ title: LocalizedStringKey, text: Binding<String>, id: String) -> some View {
            let binding = Binding<String>(
                get: { hidden && !(focused == id && typed == id) ? "" : text.wrappedValue },
                set: {
                    text.wrappedValue = $0; typed = id
                })
            return NativeInvestmentFieldLayout {
                Text.shell(title).fixedSize(horizontal: false, vertical: true)
                TextField(text: binding) {
                    Text.shell(hidden ? "Amounts are hidden" : "Value").foregroundStyle(Lumen.secondaryInk)
                }
                .keyboardType(.numbersAndPunctuation).autocorrectionDisabled().focused($focused, equals: id)
                .accessibilityIdentifier(id)
                .accessibilityLabel(Text.shell(title))
            }.id(id)
        }
        var parsed: NativeInvestmentOpening? {
            guard
                let quantity = NativeLocalizedDecimalInput.value(
                    quantityText, maximumFractionDigits: asset.asset.definition.quantityPrecision,
                    localeIdentifier: locale.identifier),
                let ownership = NativeLocalizedDecimalInput.value(
                    ownershipText, maximumFractionDigits: 126, localeIdentifier: locale.identifier)
            else { return nil }
            let cost: Money?
            if knownCost {
                guard
                    let amount = NativeLocalizedDecimalInput.value(
                        costText, maximumFractionDigits: 128, localeIdentifier: locale.identifier)
                else { return nil }
                cost = Money(amount, currency: input.currency)
            } else {
                cost = nil
            }
            return NativeInvestmentOpening.value(quantity: quantity, ownershipPercent: ownership, cost: cost)
        }
    }
#endif
