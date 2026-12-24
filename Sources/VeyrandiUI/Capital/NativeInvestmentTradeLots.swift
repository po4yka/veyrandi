#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    extension NativeInvestmentTradeForm {
        var selectedLotFields: some View {
            Group {
                Text.shell("Select lot quantities for this sale.").font(Font.allo(.footnote))
                if inventory.isEmpty { Text.shell("Lot inventory is unavailable") }
                ForEach(inventory, id: \.lot.id) { lot in
                    VStack(alignment: .leading, spacing: 8) {
                        if let date = NativeFinancialDay.display(lot.acquired) { Text(date, style: .date) }
                        LabeledContent {
                            Text(
                                verbatim: hidden
                                    ? Localizer(locale: locale)("Amounts are hidden")
                                    : lot.quantity.decimalValue.formatted(
                                        .number.locale(locale).precision(.fractionLength(0...38)))
                            ).foregroundStyle(Lumen.secondaryInk)
                        } label: {
                            Text.shell("Available quantity")
                        }
                        Text.shell("Selected lot quantity").fixedSize(horizontal: false, vertical: true)
                        TextField(text: lotBinding(lot)) {
                            Text.shell("Selected lot quantity").foregroundStyle(Lumen.secondaryInk)
                        }
                        .fieldKeyboard(.decimalPad)
                        .focused($focused, equals: lot.lot.id.rawValue.uuidString)
                        .accessibilityIdentifier("native.investment.trade.lot." + lot.lot.id.rawValue.uuidString)
                        .accessibilityLabel(Text.shell("Selected lot quantity"))
                    }
                }
                Text.shell("Selected lot quantities must match the trade quantity.").font(Font.allo(.footnote))
            }
        }
        var selectedLotQuantities: [SpecificLotQuantity]? {
            guard input.side == .sell, input.source.position.basis.costPolicy == .selectedLots else { return [] }
            var selected: [SpecificLotQuantity] = []
            for lot in inventory {
                guard let text = lotQuantities[lot.lot.id], !text.isEmpty else { continue }
                guard
                    let quantity = NativeLocalizedDecimalInput.value(
                        text, maximumFractionDigits: 38, localeIdentifier: locale.identifier)
                else { return nil }
                if quantity.isZero { continue }
                guard let value = NativeInvestmentCalculation.lotQuantity(lot: lot.lot, quantity: quantity) else {
                    return nil
                }
                selected.append(value)
            }
            return selected
        }
        private var inventory: [CostInventoryLot] {
            guard let read = ledger.financialRead,
                let calculation = NativeInvestmentCalculation.value(
                    input.source, read: read, cutoff: input.date, at: ledger.now())
            else { return [] }
            return calculation.cost.value?.inventory.lots ?? []
        }
        private func lotBinding(_ lot: CostInventoryLot) -> Binding<String> {
            let id = lot.lot.id.rawValue.uuidString
            return .init(
                get: { hidden && !(focused == id && typed == id) ? "" : lotQuantities[lot.lot.id] ?? "" },
                set: {
                    lotQuantities[lot.lot.id] = $0; typed = id
                })
        }
    }
#endif
