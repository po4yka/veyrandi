#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Challenges (F-266): a period with an allowance for a scope. The status copy is neutral: no badge, level, or
    /// celebration.
    struct NativeChallengesSection: View {
        let session: NativePurchaseSession
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @State private var adding = false

        var body: some View {
            Section {
                Button {
                    adding = true
                } label: {
                    Text.shell("Add challenge")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.purchases.challenge.add")
                // On the row, not the Section: a Section applies a modifier to its header, rows, and footer, and the
                // sheet then closes itself.
                .sheet(isPresented: $adding) { NativeChallengeForm(session: session) }
                ForEach(session.book.challenges) { challenge in row(challenge) }
            } header: {
                Text.shell("Challenges")
            }
        }

        private var text: NativePurchaseText { .init(locale: locale, hidden: hidden) }

        private func row(_ challenge: NativeSpendingChallenge) -> some View {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: challenge.name).font(.headline)
                Text(verbatim: "\(text.day(challenge.period.start)) – \(text.day(challenge.period.end))")
                    .font(.footnote).foregroundStyle(.secondary)
                if let book = ledger.book, let today = NativeFinancialDay.current(referenceDate) {
                    status(challenge, book: book, today: today)
                    days(challenge, book: book, today: today)
                }
            }
            .swipeActions {
                Button(role: .destructive) {
                    Task { await session.update { $0.challenges.removeAll { $0.id == challenge.id } } }
                } label: {
                    Text.shell("Delete")
                }
            }
            .accessibilityIdentifier("native.purchases.challenge.\(challenge.id.uuidString)")
        }

        @ViewBuilder private func status(
            _ challenge: NativeSpendingChallenge, book: LedgerBook, today: FinancialDate
        ) -> some View {
            let captures = session.book.captures
            switch try? NativeChallenges.status(challenge, ledger: book, captures: captures, today: today) {
            case .over(let spent, let records)?:
                Text.shell("Over · records: \(records.count)").font(.subheadline)
                if !hidden { Text.shell("Spent \(text.money(spent))").font(.footnote) }
            case .unknown(let drafts, _)?:
                Text.shell("Unknown · drafts to review: \(drafts)").font(.subheadline)
            case .onTrack(let left)?:
                if hidden {
                    Text.shell("On track").font(.subheadline)
                } else {
                    Text.shell("On track · \(text.money(left)) left").font(.subheadline)
                }
            case nil:
                Text.shell("Unavailable")
            }
        }

        @ViewBuilder private func days(
            _ challenge: NativeSpendingChallenge, book: LedgerBook, today: FinancialDate
        ) -> some View {
            let captures = session.book.captures
            let result = try? NativeChallenges.days(challenge, ledger: book, captures: captures, today: today)
            if let states = result {
                let avoided = states.filter { $0.state == .avoided }.count
                let consumed = states.filter { $0.state == .consumed }.count
                Text.shell("Days without spending: \(avoided). Days with spending: \(consumed).")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
    }

    /// Adds a challenge with a period, a scope of categories or payees, and an allowance (zero for no spending).
    struct NativeChallengeForm: View {
        let session: NativePurchaseSession
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) private var locale
        @State private var name = ""
        @State private var start = Date()
        @State private var end = Date().addingTimeInterval(29 * 86_400)
        @State private var categories: Set<EntityID<VeyrandiCore.Category>> = []
        @State private var payees: Set<EntityID<Counterparty>> = []
        @State private var allowance = "0"
        @State private var currency: Currency?
        @State private var failed = false

        var body: some View {
            NavigationStack {
                Form {
                    periodSection
                    categoriesSection
                    payeesSection
                    if failed { Text.shell("Enter a name, choose a category or a payee, and an allowance.") }
                }
                .navigationTitle(Text.shell("Add challenge"))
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
                        .accessibilityIdentifier("native.purchases.challenge.save")
                    }
                }
                .onAppear { currency = currency ?? currencies.first }
            }
        }

        @ViewBuilder private var periodSection: some View {
            Section {
                TextField(text: $name) { Text.shell("Name") }
                DatePicker(selection: $start, displayedComponents: .date) { Text.shell("Start") }
                DatePicker(selection: $end, in: start..., displayedComponents: .date) { Text.shell("End") }
                TextField(text: $allowance) { Text.shell("Allowance") }.keyboardType(.decimalPad)
                Picker(selection: $currency) {
                    ForEach(currencies, id: \.code) { Text(verbatim: $0.code).tag(Optional($0)) }
                } label: {
                    Text.shell("Currency")
                }
            } footer: {
                Text.shell("An allowance of 0 is a no-spend period.")
            }
        }

        @ViewBuilder private var categoriesSection: some View {
            Section {
                ForEach(NativePurchaseCatalog.categories(ledger.book), id: \.id) { category in
                    Toggle(isOn: member(category.id, in: $categories)) { Text(verbatim: category.name) }
                }
            } header: {
                Text.shell("Categories")
            }
        }

        @ViewBuilder private var payeesSection: some View {
            Section {
                ForEach(NativePurchaseCatalog.payees(ledger.book), id: \.id) { payee in
                    Toggle(isOn: member(payee.id, in: $payees)) { Text(verbatim: payee.name) }
                }
            } header: {
                Text.shell("Payees")
            }
        }

        private var currencies: [Currency] {
            var seen: Set<String> = []
            return (ledger.book?.units ?? []).filter { $0.metadata.state.isActive }.map(\.currency)
                .filter { seen.insert($0.code).inserted }
        }

        private func member<ID: Hashable>(_ id: ID, in set: Binding<Set<ID>>) -> Binding<Bool> {
            Binding(
                get: { set.wrappedValue.contains(id) },
                set: { if $0 { set.wrappedValue.insert(id) } else { set.wrappedValue.remove(id) } })
        }

        private func save() async {
            guard let currency, let first = NativeFinancialDay.from(start), let last = NativeFinancialDay.from(end),
                let money = try? LocalizedMoneyInput.parse(allowance, currency: currency, locale: locale)
            else { failed = true; return }
            let saved = await session.update { book in
                book.challenges.append(
                    try NativeSpendingChallenge(
                        name: name, period: .init(start: first, end: last), categories: categories, payees: payees,
                        allowance: money))
            }
            if saved { dismiss() } else { failed = true }
        }
    }
#endif
