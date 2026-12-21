#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    extension NativeInvestmentTradeForm {
        var fields: some View {
            Section {
                Picker(selection: unit) {
                    Text.shell("Choose account").tag(Optional<String>.none)
                    ForEach(availableUnits, id: \.id) { value in
                        Text(verbatim: accountName(value)).tag(Optional(value.id.rawValue.uuidString))
                    }
                } label: {
                    Text.shell("Account")
                }
                .accessibilityIdentifier("native.investment.trade.account")
                Text(verbatim: input.source.costCurrency.code)
                field("Trade quantity", text: $quantityText, id: "native.investment.trade.quantity")
                field("Gross trade amount", text: $grossText, id: "native.investment.trade.gross")
                field("Fee", text: $feeText, id: "native.investment.trade.fee")
                if input.side == .sell && input.source.position.basis.costPolicy == .selectedLots { selectedLotFields }
                DatePicker(selection: tradeDate, displayedComponents: .date) { Text.shell("Date") }
                    .accessibilityIdentifier("native.investment.trade.date")
                if let date = NativeFinancialDay.display(input.source.position.basis.asOf) {
                    LabeledContent {
                        Text(date, style: .date).foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Position date")
                    }
                }
                Text.shell("Trades must be after the position date.").font(Font.allo(.footnote))
                Text.shell("This records a local trade. It does not instruct a broker.").font(Font.allo(.footnote))
            }
            .disabled(busy)
        }
        private func field(_ title: LocalizedStringKey, text: Binding<String>, id: String) -> some View {
            LabeledContent {
                TextField(
                    text: Binding(
                        get: { hidden && !(focused == id && typed == id) ? "" : text.wrappedValue },
                        set: {
                            text.wrappedValue = $0; typed = id
                        })
                ) {
                    Text.shell(hidden ? "Amounts are hidden" : "Value").foregroundStyle(Lumen.secondaryInk)
                }
                .keyboardType(.decimalPad).focused($focused, equals: id).accessibilityIdentifier(id)
                .accessibilityLabel(Text.shell(title))
            } label: {
                Text.shell(title)
            }
        }
        var parsed: NativeInvestmentTradeAmounts? {
            guard
                let asset = ledger.book?.capital.assets.first(where: { $0.asset.id == input.source.position.asset.id }),
                let quantity = NativeLocalizedDecimalInput.value(
                    quantityText, maximumFractionDigits: asset.asset.definition.quantityPrecision,
                    localeIdentifier: locale.identifier),
                let gross = LocalizedMoneyInput.money(
                    grossText, currency: input.source.costCurrency, locale: locale),
                let fees = LocalizedMoneyInput.money(feeText, currency: input.source.costCurrency, locale: locale)
            else { return nil }
            return .init(quantity: quantity, gross: gross, fees: fees)
        }
        private var unit: Binding<String?> {
            .init(
                get: { input.unit?.id.rawValue.uuidString },
                set: { value in
                    input.unit = value.flatMap(UUID.init(uuidString:)).map {
                        .init(spaceID: input.source.position.metadata.spaceID, id: EntityID<AccountUnit>($0))
                    }
                })
        }
        private var availableUnits: [AccountUnit] {
            ledger.book?.units.filter { unit in
                unit.currency == input.source.costCurrency && unit.metadata.state.isActive
                    && ledger.book?.accounts.contains(where: { $0.id == unit.account.id && $0.metadata.state.isActive })
                        == true
                    && (input.source.position.account == nil || input.source.position.account == unit.account)
            } ?? []
        }
        private func accountName(_ unit: AccountUnit) -> String {
            let name =
                hidden
                ? Localizer(locale: locale)("Account")
                : ledger.book?.accounts.first { $0.id == unit.account.id }?.name ?? ""
            return name + " · " + unit.currency.code
        }
        private var tradeDate: Binding<Date> {
            .init(
                get: { NativeFinancialDay.display(input.date) ?? ledger.now() },
                set: { if let date = NativeFinancialDay.from($0) { input.date = date } })
        }
    }
#endif
