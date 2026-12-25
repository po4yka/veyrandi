#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    extension NativePurchaseCheckForm {
        struct Fields: Equatable {
            let name: String
            let note: String
            let amount: String
            let currency: Currency?
            let category: EntityID<VeyrandiCore.Category>?
            let repeats: NativeRepeat?
            let parts: NativePartsFields?
        }

        private var fields: Fields {
            .init(
                name: name, note: note, amount: amount, currency: currency, category: category, repeats: repeats,
                parts: inParts ? parts : nil)
        }

        var edited: Bool { initial.map { $0 != fields } ?? false }

        func fill() {
            guard initial == nil else { return }
            defer { initial = fields }
            if let prefill {
                name = prefill.name
                category = prefill.category
                if let price = prefill.price {
                    currency = price.currency
                    if !hidden { amount = LocalizedMoneyInput.text(price, locale: locale) }
                }
            }
            currency = currency ?? plan?.currency ?? currencies.first
            guard let plan, name.isEmpty else { return }
            name = plan.name
            category = plan.category
            if !hidden, let estimate = plan.estimate { amount = LocalizedMoneyInput.text(estimate, locale: locale) }
        }

        var inputSection: some View {
            Section {
                NativePurchaseInputField(
                    label: "Item", value: $name, identifier: "native.purchases.check.name", numeric: false,
                    editing: $editing)
                NativePurchaseInputField(
                    label: "Price", value: $amount, identifier: "native.purchases.check.price", editing: $editing
                )
                .id("price.\(currency?.code ?? "")")
                LumenPicker(selection: Binding(get: { currency }, set: chooseCurrency)) {
                    ForEach(currencies, id: \.code) { Text(verbatim: $0.code).tag(Optional($0)) }
                } label: {
                    Text.shell("Currency")
                }
                .accessibilityIdentifier("native.purchases.check.currency")
                if !hidden {
                    LumenPicker(selection: $category) {
                        Text.shell("None").tag(EntityID<VeyrandiCore.Category>?.none)
                        ForEach(NativePurchaseCatalog.categories(ledger.book), id: \.id) {
                            Text(verbatim: $0.name).tag(Optional($0.id))
                        }
                    } label: {
                        Text.shell("Category")
                    }
                    .accessibilityIdentifier("native.purchases.check.category")
                }
                TextField(text: $note, axis: .vertical) {
                    Text.shell("Link or note").foregroundStyle(Lumen.secondaryInk)
                }
                .textContentType(.URL)
                .focused($editing, equals: "native.purchases.check.note")
                .accessibilityIdentifier("native.purchases.check.note")
                LumenPicker(selection: $repeats) {
                    Text.shell("Does not repeat").tag(NativeRepeat?.none)
                    Text.shell("Every week").tag(Optional(NativeRepeat.weekly))
                    Text.shell("Every month").tag(Optional(NativeRepeat.monthly))
                    Text.shell("Every year").tag(Optional(NativeRepeat.yearly))
                } label: {
                    Text.shell("Repeats")
                }
            }
        }

    }
#endif
