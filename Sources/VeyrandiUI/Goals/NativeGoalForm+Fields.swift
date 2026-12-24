#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    extension NativeGoalForm {
        var nameField: some View {
            VStack(alignment: .leading, spacing: 8) {
                Text.shell("Name").font(Font.allo(.subheadline)).accessibilityHidden(true)
                TextField(text: nameText, prompt: Text(verbatim: "")) { Text.shell("Name") }
                    .focused($focused, equals: "native.goal.name")
                    .accessibilityLabel(Text.shell("Name"))
                    .accessibilityIdentifier("native.goal.name")
            }
        }

        @ViewBuilder var amountError: some View {
            if let currency = input.currency, !hidden, !amountText.isEmpty {
                let value = LocalizedMoneyInput.money(amountText, currency: currency, locale: inputLocale)
                if value?.isPositive != true {
                    Text.shell(
                        value == nil
                            ? "Check the amount for the selected currency." : "Enter an amount greater than zero."
                    )
                    .font(Font.allo(.footnote))
                }
            }
        }

        var savingsUnits: [AccountUnit] {
            guard let book = ledger.book, let currency = input.currency else { return [] }
            return book.units.filter { unit in
                (unit.metadata.state.isActive && unit.currency == currency
                    && book.accounts.contains {
                        $0.id == unit.account.id && $0.metadata.state.isActive && $0.inclusion.liquidFunding
                    }) || unit.id == input.account
            }
        }

        var accountPicker: some View {
            LumenPicker(selection: $input.account) {
                Text.shell("None").tag(EntityID<AccountUnit>?.none)
                ForEach(savingsUnits, id: \.id) { unit in
                    Text(verbatim: accountName(unit)).tag(Optional(unit.id))
                }
            } label: {
                Text.shell("Savings account")
            }
            .frame(minHeight: 44)
            .accessibilityIdentifier("native.goal.account")
        }

        func accountName(_ unit: AccountUnit) -> String {
            guard let book = ledger.book,
                let name = NativeAccountUnitLabel.textIfInBook(
                    for: .init(spaceID: unit.metadata.spaceID, id: unit.id), in: book, hidden: hidden,
                    locale: inputLocale)
            else { return unit.currency.code }
            return name
        }

        func moneyField(_ title: LocalizedStringKey, text: Binding<String>, identifier: String) -> some View {
            VStack(alignment: .leading, spacing: 8) {
                Text.shell(title).fixedSize(horizontal: false, vertical: true).accessibilityHidden(true)
                TextField(
                    text: Binding(
                        get: {
                            nameDisplay.text(
                                text.wrappedValue, hidden: hidden,
                                focused: focused == identifier && editedExtra == identifier)
                        },
                        set: { value in
                            if let replacement = nameDisplay.replace(
                                value, hidden: hidden, focused: focused == identifier)
                            {
                                editedExtra = identifier
                                text.wrappedValue = replacement
                            }
                        }),
                    prompt: Text(verbatim: hidden && !text.wrappedValue.isEmpty ? "•••" : "0")
                        .foregroundStyle(Lumen.secondaryInk)
                ) { Text.shell(title).foregroundStyle(Lumen.secondaryInk) }
                .accessibilityLabel(Text.shell(title))
                .fieldKeyboard(.numbersAndPunctuation).autocorrectionDisabled()
                .focused($focused, equals: identifier).accessibilityIdentifier(identifier)
            }
        }

        var currencyPicker: some View {
            Menu {
                Picker(selection: currency) {
                    Text.shell("Choose currency").tag(Optional<String>.none)
                    NativeCurrencyOptions(identifier: "native.goal.currency")
                } label: {
                    Text.shell("Currency")
                }
            } label: {
                VStack(alignment: .leading, spacing: 8) {
                    Text.shell("Currency").foregroundStyle(Color.primary)
                    HStack(alignment: .firstTextBaseline) {
                        selectedCurrency.fixedSize(horizontal: false, vertical: true)
                        Image(systemName: "chevron.up.chevron.down").imageScale(.small).accessibilityHidden(true)
                    }
                    .foregroundStyle(Color.accentColor)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
            }
            .disabled(input.original != nil).accessibilityIdentifier("native.goal.currency")
        }

        @ViewBuilder var selectedCurrency: some View {
            if let currency = input.currency {
                Text(verbatim: currency.code)
            } else {
                Text.shell("Choose currency")
            }
        }
    }

#endif
