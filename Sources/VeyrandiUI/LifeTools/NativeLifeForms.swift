#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeLifeFormFrame<Content: View>: View {
        let draft: () -> [AnyHashable]
        var prepare: () -> Void = {}
        @Environment(\.dismiss) private var dismiss
        let title: String.LocalizationValue
        let session: NativeLifeSession
        let error: String.LocalizationValue?
        let identifier: String
        let save: () async -> Void
        @ViewBuilder let content: Content
        @AccessibilityFocusState private var errorFocused: Bool

        var body: some View {
            NavigationStack {
                LumenForm {
                    content
                    if let error {
                        LumenWords(error).foregroundStyle(Color("OverviewNegative", bundle: .presentation))
                            .accessibilityFocused($errorFocused)
                            .accessibilityIdentifier("native.life.form.error")
                    }
                }
                .lumenSheetTitle(title)
                .toolbar {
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
                .modifier(
                    NativeDraftCancellation(fields: draft, busy: session.isSaving, dismiss: dismiss, prepare: prepare)
                )
                .onChange(of: error) { _, new in errorFocused = new != nil }
            }
        }
    }

    struct NativeShoppingListForm: View {
        @Environment(NativeLedgerSession.self) private var ledger
        let session: NativeLifeSession
        let existing: NativeShoppingList?
        @Environment(\.nativeCurrencySession) private var currencySession
        @Environment(\.dismiss) private var dismiss
        @State private var name = ""
        @State private var note = ""
        @State private var currency: Currency?
        @State private var error: String.LocalizationValue?

        private func draftValues() -> [AnyHashable] {
            [name, note, currency as AnyHashable]
        }

        var body: some View {
            NativeLifeFormFrame(
                draft: draftValues, prepare: load,
                title: existing == nil ? "New shopping list" : "Edit shopping list", session: session, error: error,
                identifier: "native.life.list.save", save: save
            ) {
                TextField(text: $name) { Text.shell("List name").foregroundStyle(Lumen.secondaryInk) }
                    .accessibilityIdentifier("native.life.list.name")
                TextField(text: $note, axis: .vertical) { Text.shell("Note").foregroundStyle(Lumen.secondaryInk) }
                if existing == nil {
                    NativeLifeCurrencyPicker(currency: $currency, fallback: currencySession?.value?.reportingCurrency)
                }
            }
        }

        private func load() {
            name = existing?.name ?? name
            note = existing?.note ?? note
            currency =
                existing?.currency
                ?? NativeLifeFormat.currencies(
                    ledger.book, fallback: currencySession?.value?.reportingCurrency
                ).first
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
                    book.shoppingLists.append(
                        .init(name: valid, note: text, currency: currency, createdAt: ledger.now()))
                }
            }
            if saved { dismiss() } else { error = "Could not save" }
        }
    }

    struct NativeLifeCurrencyPicker: View {
        @Binding var currency: Currency?
        let fallback: Currency?
        @Environment(NativeLedgerSession.self) private var ledger

        var body: some View {
            let currencies = NativeLifeFormat.currencies(ledger.book, fallback: fallback)
            LumenPicker(selection: $currency) {
                ForEach(currencies, id: \.code) { Text(verbatim: $0.code).tag(Optional($0)) }
            } label: {
                Text.shell("Currency")
            }
            .accessibilityIdentifier("native.life.currency")
        }
    }

    struct NativeLifeCategoryPicker: View {
        let title: String.LocalizationValue
        let none: LocalizedStringKey
        @Binding var category: EntityID<VeyrandiCore.Category>?
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            LumenPicker(selection: $category) {
                Text.shell(none).tag(EntityID<VeyrandiCore.Category>?.none)
                ForEach(NativePurchaseCatalog.categories(ledger.book), id: \.id) {
                    Text(verbatim: NativeNameMask.name($0.name, hidden: hidden)).tag(Optional($0.id))
                }
            } label: {
                LumenWords(title)
            }
        }
    }

    enum NativeLifeGoals {
        static func all(_ book: LedgerBook?) -> [(id: EntityID<SavingsGoal>, name: String)] {
            guard let book else { return [] }
            return book.planning.goals.compactMap { goal in
                guard goal.metadata.state.isActive,
                    let target = book.planning.targets.first(where: { $0.id == goal.target.id }),
                    target.metadata.state.isActive
                else { return nil }
                return (goal.id, target.name)
            }
        }

        static func name(_ id: EntityID<SavingsGoal>?, in book: LedgerBook?) -> String? {
            guard let id else { return nil }
            return all(book).first { $0.id == id }?.name
        }
    }

    struct NativeLifeGoalPicker: View {
        let title: String.LocalizationValue
        @Binding var goal: EntityID<SavingsGoal>?
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            LumenPicker(selection: $goal) {
                Text.shell("None").tag(EntityID<SavingsGoal>?.none)
                ForEach(NativeLifeGoals.all(ledger.book), id: \.id) {
                    Text(verbatim: NativeNameMask.name($0.name, hidden: hidden)).tag(Optional($0.id))
                }
            } label: {
                LumenWords(title)
            }
        }
    }

    struct NativeLifeHabitPicker: View {
        let title: String.LocalizationValue
        let habits: [NativeHabit]
        @Binding var habit: EntityID<HabitRule>?

        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            LumenPicker(selection: $habit) {
                Text.shell("None").tag(EntityID<HabitRule>?.none)
                ForEach(habits.filter { !$0.archived || $0.id == habit }) {
                    Text(verbatim: NativeNameMask.name($0.name, hidden: hidden)).tag(Optional($0.id))
                }
            } label: {
                LumenWords(title)
            }
        }
    }
#endif
