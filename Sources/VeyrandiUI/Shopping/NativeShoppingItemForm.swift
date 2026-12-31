#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeShoppingItemForm: View {
        let session: NativeLifeSession
        let list: NativeShoppingList
        let existing: NativeShoppingItem?
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dismiss) private var dismiss
        @State private var name = ""
        @State private var quantity = "1"
        @State private var unit = ""
        @State private var price = ""
        @State private var discount = ""
        @State private var tax = ""
        @State private var inBasket = false
        @State private var category: EntityID<VeyrandiCore.Category>?
        @State private var error: String.LocalizationValue?
        @State private var loaded = false

        private func draftValues() -> [AnyHashable] {
            [name, quantity, unit, price, discount, tax, inBasket, category as AnyHashable]
        }

        var body: some View {
            NativeLifeFormFrame(
                draft: draftValues, prepare: load,
                title: existing == nil ? "Add item" : "Edit item", session: session, error: error,
                identifier: "native.life.item.save", save: save
            ) {
                TextField(text: $name) { Text.shell("Item name").foregroundStyle(Lumen.secondaryInk) }
                    .accessibilityIdentifier("native.life.item.name")
                TextField(text: $quantity) { Text.shell("Quantity").foregroundStyle(Lumen.secondaryInk) }
                    .fieldKeyboard(.decimalPad)
                    .accessibilityIdentifier("native.life.item.quantity")
                TextField(text: $unit) { Text.shell("Unit").foregroundStyle(Lumen.secondaryInk) }
                NativeLifeAmountField(
                    title: "Estimated unit price \u{00B7} optional", text: $price, identifier: "native.life.item.price",
                    wrapsHint: true)
                LabeledContent {
                    Text(verbatim: list.currency.code).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Currency")
                }
                NativeLifeAmountField(title: "Line discount", text: $discount, identifier: "native.life.item.discount")
                TextField(text: $tax) { Text.shell("Tax, percent").foregroundStyle(Lumen.secondaryInk) }
                    .fieldKeyboard(.decimalPad)
                    .accessibilityIdentifier("native.life.item.tax")
                if !hidden { estimate }
                Toggle(isOn: $inBasket) { Text.shell("In basket") }
                NativeLifeCategoryPicker(title: "Category", none: "None", category: $category)
            }
        }

        private func load() {
            guard !loaded else { return }
            loaded = true
            guard let existing else {
                unit = Localizer(locale: locale)("pieces")
                return
            }
            name = existing.name
            quantity = existing.quantity.decimalValue.formatted(.number.locale(locale).grouping(.never))
            unit = existing.unit
            price = existing.unitPrice.map { NativeLifeFormat.input($0, locale: locale) } ?? ""
            discount = existing.discount.map { NativeLifeFormat.input($0, locale: locale) } ?? ""
            tax = existing.taxPercent.map { $0.decimalValue.formatted(.number.locale(locale).grouping(.never)) } ?? ""
            inBasket = existing.inBasket
            category = existing.category
        }

        private func money(_ text: String) throws -> Money? {
            guard NativeLifeFormat.optionalText(text) != nil else { return nil }
            let value = try LocalizedMoneyInput.parse(text, currency: list.currency, locale: locale)
            guard !value.isNegative else { throw DomainValidationError.invalidValue("negative amount") }
            return value
        }

        private func decimal(_ text: String, scale: Int) throws -> ExactDecimal? {
            guard NativeLifeFormat.optionalText(text) != nil else { return nil }
            return try NativeLocalizedDecimalInput.parse(
                text, maximumFractionDigits: scale, localeIdentifier: locale.identifier)
        }

        @ViewBuilder private var estimate: some View {
            if let preview {
                VStack(alignment: .leading, spacing: 8) {
                    if let amount = preview.tax {
                        NativeLifeMoneyRow(title: "Before tax", value: preview.beforeTax, estimated: true)
                        NativeLifeMoneyRow(title: "Tax", value: amount, estimated: true)
                    }
                    NativeLifeMoneyRow(
                        title: "Estimated total", value: preview.total, identifier: "native.life.item.total",
                        estimated: true
                    )
                    .fontWeight(.medium)
                }
            }
        }

        private var preview: NativeShoppingEstimate.LinePreview? {
            guard let candidate = item(report: { _ in }) else { return nil }
            do { return try NativeShoppingEstimate.preview(candidate) } catch { return nil }
        }

        private func item(report: (String.LocalizationValue) -> Void) -> NativeShoppingItem? {
            guard let valid = NativeLifeFormat.name(name) else {
                report("Enter a name of up to 80 characters.")
                return nil
            }
            guard let units = DomainText.label(unit, maximumLength: 40) else {
                report("Enter a unit of up to 40 characters.")
                return nil
            }
            let count: ExactDecimal
            do {
                guard let value = try decimal(quantity, scale: 6), value.isPositive else {
                    throw DomainValidationError.invalidValue("shopping quantity")
                }
                count = value
            } catch {
                report("Enter a positive quantity.")
                return nil
            }
            let percent: ExactDecimal?
            do { percent = try decimal(tax, scale: 4) } catch {
                report("Enter a tax rate from 0 to 100 percent.")
                return nil
            }
            guard percent.map({ !$0.isNegative && $0 <= ExactDecimal(integer: 100) }) ?? true else {
                report("Enter a tax rate from 0 to 100 percent.")
                return nil
            }
            let item: NativeShoppingItem
            do {
                item = NativeShoppingItem(
                    id: existing?.id ?? UUID(), name: valid, quantity: count, unit: units,
                    unitPrice: try money(price), discount: try money(discount), taxPercent: percent,
                    inBasket: inBasket, category: category)
            } catch {
                report("Enter a valid amount.")
                return nil
            }
            guard NativeShoppingEstimate.discountExceedsLineIfAvailable(item) == false else {
                report("The discount exceeds the line amount.")
                return nil
            }
            return item
        }

        private func save() async {
            guard let item = item(report: { error = $0 }) else { return }
            let saved = await session.update { book in
                let index = try book.shoppingPosition(list.id)
                if let position = book.shoppingLists[index].items.firstIndex(where: { $0.id == item.id }) {
                    book.shoppingLists[index].items[position] = item
                } else {
                    book.shoppingLists[index].items.append(item)
                }
            }
            if saved { dismiss() } else { error = "Could not save" }
        }
    }
#endif
