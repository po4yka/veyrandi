#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Wait by price of this space (owner decision 2026-10-16): each row starts a wait at a price in the reporting
    /// currency. A price below the first row has no wait. A commitment can only make a wait longer.
    struct NativeWaitTiersPage: View {
        let session: NativePurchaseSession
        let currency: Currency
        @Environment(\.locale) private var locale
        @State private var rows: [Field] = []
        @State private var failed = false

        struct Field: Identifiable, Equatable {
            let id = UUID()
            var from: String
            var days: Int
        }

        var body: some View {
            Form {
                Section {
                    ForEach($rows) { $row in
                        HStack {
                            TextField(text: $row.from) { Text.shell("Price from") }
                                .keyboardType(.decimalPad)
                                .accessibilityIdentifier("native.purchases.tiers.from")
                            Text(verbatim: currency.code).foregroundStyle(.secondary)
                            Stepper(value: $row.days, in: 1...365) { Text.shell("\(row.days) days") }
                                .fixedSize()
                                .accessibilityIdentifier("native.purchases.tiers.days")
                        }
                    }
                    .onDelete { rows.remove(atOffsets: $0) }
                    Button {
                        rows.append(.init(from: "", days: 1))
                    } label: {
                        Text.shell("Add a price")
                    }
                    .disabled(rows.count >= 12)
                    .accessibilityIdentifier("native.purchases.tiers.add")
                } footer: {
                    Text.shell("Below the first price there is no wait.")
                }
                Section {
                    Button {
                        rows = Self.fields(.standard, locale: locale)
                    } label: {
                        Text.shell("Use the standard waits")
                    }
                    if failed {
                        Text.shell("Enter each price above zero, once. A higher price cannot wait fewer days.")
                            .foregroundStyle(Color("OverviewNegative", bundle: .module))
                            .accessibilityIdentifier("native.purchases.tiers.invalid")
                    }
                    if session.failed {
                        Text.shell("Could not save. Your last change was not kept. Try again.")
                    }
                }
            }
            .navigationTitle(Text.shell("Wait by price"))
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        Task { await save() }
                    } label: {
                        Text.shell("Save")
                    }
                    .disabled(tiers == nil || tiers == session.book.settings.waitTiers)
                    .accessibilityIdentifier("native.purchases.tiers.save")
                }
            }
            .onAppear { rows = Self.fields(session.book.settings.waitTiers, locale: locale) }
            .onChange(of: rows) { failed = tiers == nil }
        }

        private static func fields(_ tiers: NativeWaitTiers, locale: Locale) -> [Field] {
            tiers.rows.map { .init(from: NativeOverviewInputText.number($0.from, locale: locale), days: $0.days) }
        }

        /// The typed rows as tiers; nil while a price is empty, not a number, or not valid.
        private var tiers: NativeWaitTiers? {
            let parsed = rows.map { row in
                (try? LocalizedMoneyInput.parse(row.from, currency: currency, locale: locale)).map {
                    NativeWaitTiers.Row(from: $0.amount, days: row.days)
                }
            }
            guard parsed.allSatisfy({ $0 != nil }) else { return nil }
            return try? NativeWaitTiers(rows: parsed.compactMap { $0 })
        }

        private func save() async {
            guard let tiers else { return }
            await session.update { $0.settings.waitTiers = tiers }
        }
    }
#endif
