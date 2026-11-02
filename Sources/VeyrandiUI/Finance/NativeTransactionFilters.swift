#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiCore

    /// Filter changes are a sheet-local draft until Apply. Cancel preserves the investigation context.
    struct NativeTransactionFilters: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Binding private var query: NativeTransactionQuery
        @State private var draft: NativeTransactionQuery
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss

        init(query: Binding<NativeTransactionQuery>) {
            _query = query
            _draft = State(initialValue: query.wrappedValue)
        }

        var body: some View {
            NavigationStack {
                Form {
                    if let book = ledger.book {
                        accountPicker(book)
                        purposePicker
                        categoryPicker(book)
                        currencyPicker(book)
                    }
                    Toggle(isOn: dated) { Text.shell("Date range") }
                    if draft.start != nil {
                        DatePicker(selection: date(\.start), displayedComponents: .date) { Text.shell("Start date") }
                        DatePicker(selection: date(\.end), displayedComponents: .date) { Text.shell("End date") }
                    }
                    Button {
                        draft = NativeTransactionQuery(); draft.text = query.text
                    } label: {
                        Text.shell("Clear filters")
                    }
                    .buttonStyle(.actionCapsule)
                }
                .navigationTitle(Text.shell("Filters"))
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
                            query = draft; dismiss()
                        } label: {
                            Text.shell("Apply")
                        }
                        .disabled(!validDates).accessibilityIdentifier("native.transactions.applyFilters")
                    }
                }
            }
        }

        private func accountPicker(_ book: LedgerBook) -> some View {
            Picker(selection: $draft.account) {
                Text.shell("Any value").tag(nil as ScopedReference<AccountUnit>?)
                ForEach(book.units, id: \.id) { unit in
                    let name = book.accounts.first { $0.id == unit.account.id }?.name ?? unit.currency.code
                    Text(verbatim: "\(name) · \(unit.currency.code)")
                        .tag(Optional(ScopedReference<AccountUnit>(spaceID: book.spaceID, id: unit.id)))
                }
            } label: {
                Text.shell("Account")
            }
        }

        private var purposePicker: some View {
            Picker(selection: $draft.purpose) {
                Text.shell("Any value").tag(nil as ComponentPurpose?)
                ForEach(ComponentPurpose.allCases, id: \.self) { purpose in
                    Text.shell(LocalizedStringKey(purpose.nativeTitle)).tag(Optional(purpose))
                }
            } label: {
                Text.shell("Record type")
            }
        }

        private func categoryPicker(_ book: LedgerBook) -> some View {
            Picker(selection: $draft.category) {
                Text.shell("Any value").tag(nil as ScopedReference<VeyrandiCore.Category>?)
                ForEach(book.catalog.categories, id: \.id) { category in
                    Text(verbatim: category.name)
                        .tag(Optional(ScopedReference<VeyrandiCore.Category>(spaceID: book.spaceID, id: category.id)))
                }
            } label: {
                Text.shell("Category")
            }
        }

        private func currencyPicker(_ book: LedgerBook) -> some View {
            Picker(selection: $draft.currency) {
                Text.shell("Any value").tag(nil as Currency?)
                ForEach(Set(book.units.map(\.currency)).sorted { $0.code < $1.code }, id: \.self) { currency in
                    Text(verbatim: currency.code).tag(Optional(currency))
                }
            } label: {
                Text.shell("Currency")
            }
        }

        private var dated: Binding<Bool> {
            Binding(
                get: { draft.start != nil },
                set: { value in
                    draft.start = value ? NativeFinancialDay.current(referenceDate) : nil
                    draft.end = draft.start
                })
        }

        private var validDates: Bool {
            guard let start = draft.start, let end = draft.end else { return true }
            return start <= end
        }

        private func date(_ path: WritableKeyPath<NativeTransactionQuery, FinancialDate?>) -> Binding<Date> {
            Binding(
                get: { draft[keyPath: path].flatMap(NativeFinancialDay.display) ?? Date() },
                set: { value in
                    let parts = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: value)
                    guard let year = parts.year, let month = parts.month, let day = parts.day else { return }
                    draft[keyPath: path] = try? FinancialDate(year: year, month: month, day: day)
                })
        }
    }
#endif
