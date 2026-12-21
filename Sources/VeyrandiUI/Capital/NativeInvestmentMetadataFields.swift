#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    extension NativeInvestmentMetadataForm {
        var fields: some View {
            Section {
                field("Asset name", text: $input.name, id: "native.investment.asset.name")
                field("Symbol", text: $input.symbol, id: "native.investment.asset.symbol")
                field("Quantity unit", text: $input.unitName, id: "native.investment.asset.unitName")
                Stepper(value: $input.quantityPrecision, in: 0...38) {
                    LabeledContent {
                        Text(verbatim: input.quantityPrecision.formatted(.number.locale(locale))).monospacedDigit()
                            .foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Decimal places in quantity").fixedSize(horizontal: false, vertical: true)
                    }
                }
                .accessibilityIdentifier("native.investment.asset.precision")
                LabeledContent {
                    TextField(value: $input.manualFreshnessDays, format: .number.locale(locale)) {
                        Text.shell("Days").foregroundStyle(Lumen.secondaryInk)
                    }
                    .keyboardType(.numberPad).multilineTextAlignment(.trailing).monospacedDigit()
                    .focused($focused, equals: "native.investment.asset.freshness")
                    .accessibilityIdentifier("native.investment.asset.freshness")
                    .accessibilityLabel(Text.shell("Price freshness, days"))
                } label: {
                    Text.shell("Price freshness, days").fixedSize(horizontal: false, vertical: true)
                }
                Text.shell("Changes this asset in every holding. Quantities, costs and prices stay unchanged.")
                    .font(Font.allo(.footnote)).fixedSize(horizontal: false, vertical: true)
            }
            .disabled(busy)
        }
        private func field(_ title: LocalizedStringKey, text: Binding<String>, id: String) -> some View {
            let binding = Binding<String>(
                get: { hidden && !(focused == id && typed == id) ? "" : text.wrappedValue },
                set: {
                    text.wrappedValue = $0; typed = id
                })
            return VStack(alignment: .leading, spacing: 8) {
                Text.shell(title).fixedSize(horizontal: false, vertical: true)
                TextField(text: binding) {
                    Text.shell(hidden ? "Amounts are hidden" : "Value").foregroundStyle(Lumen.secondaryInk)
                }
                .focused($focused, equals: id).accessibilityIdentifier(id).accessibilityLabel(Text.shell(title))
            }
        }
    }
#endif
