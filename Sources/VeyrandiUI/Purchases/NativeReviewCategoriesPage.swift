#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeReviewCategoriesPage: View {
        let session: NativePurchaseSession
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.nativeCurrencySession) private var currency

        var body: some View {
            LumenList {
                Section {
                    ForEach(NativePurchaseCatalog.categories(ledger.book), id: \.id) { category in
                        Toggle(isOn: reviewed(category.id)) { Text(verbatim: category.name) }
                    }
                } header: {
                    Text.shell("Review purchases of \(minimum) or more in").foregroundStyle(Lumen.secondaryInk)
                }
                if session.failed { Text.shell("Could not save. Your last change was not kept. Try again.") }
            }
            .navigationTitle(Text.shell("Categories"))
            .toolbarTitleDisplayMode(.inline)
        }

        private var minimum: String {
            NativePurchaseAmountInput.reviewMinimum(
                reportingCurrency: currency?.value?.reportingCurrency, locale: locale)
        }

        private func reviewed(_ id: EntityID<VeyrandiCore.Category>) -> Binding<Bool> {
            Binding(
                get: { session.book.settings.reviewCategories.contains(id) },
                set: { value in
                    Task {
                        await session.update { book in
                            if value {
                                book.settings.reviewCategories.insert(id)
                            } else {
                                book.settings.reviewCategories.remove(id)
                            }
                        }
                    }
                })
        }
    }
#endif
