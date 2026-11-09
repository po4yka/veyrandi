#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The sheet frame of a life form: Cancel, a Save action that runs `save`, and the error line.
    struct NativeLifeFormFrame<Content: View>: View {
        let title: LocalizedStringKey
        let session: NativeLifeSession
        let error: LocalizedStringKey?
        let identifier: String
        let save: () async -> Void
        @ViewBuilder let content: Content
        @Environment(\.dismiss) private var dismiss
        @AccessibilityFocusState private var errorFocused: Bool

        var body: some View {
            NavigationStack {
                Form {
                    content
                    if let error {
                        Text.shell(error).foregroundStyle(Color("OverviewNegative", bundle: .module))
                            .accessibilityFocused($errorFocused)
                            .accessibilityIdentifier("native.life.form.error")
                    }
                }
                .navigationTitle(Text.shell(title))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Cancel")
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            Task { await save() }
                        } label: {
                            Text.shell("Save")
                        }
                        .disabled(session.isSaving)
                        .accessibilityIdentifier(identifier)
                    }
                }
                .onChange(of: error) { _, new in errorFocused = new != nil }
            }
        }
    }

    /// Creates or edits a shopping list: its name, note, and currency. The currency is fixed after creation.
    struct NativeShoppingListForm: View {
        let session: NativeLifeSession
        let existing: NativeShoppingList?
        @Environment(\.nativeCurrencySession) private var currencySession
        @Environment(\.dismiss) private var dismiss
        @State private var name = ""
        @State private var note = ""
        @State private var currency: Currency?
        @State private var error: LocalizedStringKey?

        var body: some View {
            NativeLifeFormFrame(
                title: existing == nil ? "New shopping list" : "Edit shopping list", session: session, error: error,
                identifier: "native.life.list.save", save: save
            ) {
                TextField(text: $name) { Text.shell("List name") }
                    .accessibilityIdentifier("native.life.list.name")
                TextField(text: $note, axis: .vertical) { Text.shell("Note") }
                if existing == nil {
                    NativeLifeCurrencyPicker(currency: $currency, fallback: currencySession?.value?.reportingCurrency)
                }
            }
            .onAppear {
                name = existing?.name ?? name
                note = existing?.note ?? note
            }
        }

        private func save() async {
            guard let valid = NativeLifeFormat.name(name) else {
                error = "Enter a name of up to 80 characters."
                return
            }
            let text = NativeLifeFormat.optionalText(note)
            let saved = await session.update { book in
                if let existing, let index = book.shoppingLists.firstIndex(where: { $0.id == existing.id }) {
                    book.shoppingLists[index].name = valid
                    book.shoppingLists[index].note = text
                } else {
                    guard let currency else { throw DomainValidationError.missingReference("currency") }
                    book.shoppingLists.append(.init(name: valid, note: text, currency: currency, createdAt: Date()))
                }
            }
            if saved { dismiss() } else { error = "Could not save" }
        }
    }

    /// Creates or edits a business context: its name and, at creation, its currency.
    struct NativeBusinessForm: View {
        let session: NativeLifeSession
        let existing: NativeBusiness?
        @Environment(\.nativeCurrencySession) private var currencySession
        @Environment(\.dismiss) private var dismiss
        @State private var name = ""
        @State private var currency: Currency?
        @State private var error: LocalizedStringKey?

        var body: some View {
            NativeLifeFormFrame(
                title: existing == nil ? "New business context" : "Edit business context", session: session,
                error: error, identifier: "native.life.business.save", save: save
            ) {
                TextField(text: $name) { Text.shell("Business name") }
                    .accessibilityIdentifier("native.life.business.name")
                if existing == nil {
                    NativeLifeCurrencyPicker(currency: $currency, fallback: currencySession?.value?.reportingCurrency)
                }
            }
            .onAppear { name = existing?.name ?? name }
        }

        private func save() async {
            guard let valid = NativeLifeFormat.name(name) else {
                error = "Enter a name of up to 80 characters."
                return
            }
            let saved = await session.update { book in
                if let existing, let index = book.businesses.firstIndex(where: { $0.id == existing.id }) {
                    book.businesses[index].name = valid
                } else {
                    guard let currency else { throw DomainValidationError.missingReference("currency") }
                    book.businesses.append(.init(name: valid, currency: currency))
                }
            }
            if saved { dismiss() } else { error = "Could not save" }
        }
    }

    /// The currency of a new list, window budget, or business: the account currencies and the reporting currency.
    struct NativeLifeCurrencyPicker: View {
        @Binding var currency: Currency?
        let fallback: Currency?
        @Environment(NativeLedgerSession.self) private var ledger

        var body: some View {
            let currencies = NativeLifeFormat.currencies(ledger.book, fallback: fallback)
            Picker(selection: $currency) {
                ForEach(currencies, id: \.code) { Text(verbatim: $0.code).tag(Optional($0)) }
            } label: {
                Text.shell("Currency")
            }
            .accessibilityIdentifier("native.life.currency")
            .onAppear { currency = currency ?? currencies.first }
        }
    }

    /// An optional expense category picker with a None choice.
    struct NativeLifeCategoryPicker: View {
        let title: LocalizedStringKey
        let none: LocalizedStringKey
        @Binding var category: EntityID<VeyrandiCore.Category>?
        @Environment(NativeLedgerSession.self) private var ledger

        var body: some View {
            Picker(selection: $category) {
                Text.shell(none).tag(EntityID<VeyrandiCore.Category>?.none)
                ForEach(NativePurchaseCatalog.categories(ledger.book), id: \.id) {
                    Text(verbatim: $0.name).tag(Optional($0.id))
                }
            } label: {
                Text.shell(title)
            }
        }
    }
#endif
