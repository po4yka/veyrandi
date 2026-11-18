#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Challenges (F-266): a period with an allowance for a scope. The status copy is neutral: no badge, level, or
    /// celebration.
    struct NativeChallengesSection: View {
        let session: NativePurchaseSession
        let present: (NativePurchaseSheet) -> Void
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate

        var body: some View {
            Section {
                Button {
                    present(.addChallenge)
                } label: {
                    Text.shell("Add challenge")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.purchases.challenge.add").nativeWriteControl()
                ForEach(session.book.challenges) { challenge in
                    NavigationLink {
                        NativeChallengePage(session: session, id: challenge.id)
                    } label: {
                        row(challenge)
                    }
                }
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
                if let read = ledger.financialRead, let today = NativeFinancialDay.current(referenceDate) {
                    NativeChallengeStatusText(session: session, challenge: challenge, read: read, today: today)
                    days(challenge, book: read.ledger, today: today)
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

    /// The status of a challenge: Over with its records, Unknown with drafts to review, or On track.
    struct NativeChallengeStatusText: View {
        let session: NativePurchaseSession
        let challenge: NativeSpendingChallenge
        let read: FinancialEngineRead
        let today: FinancialDate
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeCurrencySession) private var currency

        private var text: NativePurchaseText { .init(locale: locale, hidden: hidden) }

        var body: some View {
            let status = try? NativeChallenges.status(
                challenge, read: read, rates: currency?.value?.activeRates, captures: session.book.captures,
                today: today)
            switch status {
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
            case .unavailable(.missingRate(let rate))?:
                NativeCheckGapText.spent(rate, text).font(.subheadline)
            case .unavailable(let gap)?:
                NativeCheckGapText.text(gap, text).font(.subheadline)
            case nil:
                Text.shell("Unavailable")
            }
        }
    }

    /// Adds a challenge with a period, a scope of categories, payees, or tags, and an allowance (zero for no
    /// spending).
    struct NativeChallengeForm: View {
        let session: NativePurchaseSession
        /// The challenge to edit; nil adds one.
        var original: NativeSpendingChallenge?
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) private var locale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @State private var name = ""
        @State private var start = Date()
        @State private var end = Date().addingTimeInterval(29 * 86_400)
        @State private var categories: Set<EntityID<VeyrandiCore.Category>> = []
        @State private var payees: Set<EntityID<Counterparty>> = []
        @State private var tags: Set<EntityID<Tag>> = []
        @State private var allowance = "0"
        @State private var currency: Currency?
        @State private var failed = false

        var body: some View {
            NavigationStack {
                Form {
                    periodSection
                    categoriesSection
                    payeesSection
                    tagsSection
                    if failed { Text.shell("Enter a name, choose a category, a payee, or a tag, and an allowance.") }
                }
                .navigationTitle(Text.shell(original == nil ? "Add challenge" : "Edit challenge"))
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
                .onAppear(perform: fill)
            }
            .interactiveDismissDisabled()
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

        /// A book with no tag shows no empty section.
        @ViewBuilder private var tagsSection: some View {
            let all = NativePurchaseCatalog.tags(ledger.book)
            if !all.isEmpty {
                Section {
                    ForEach(all, id: \.id) { tag in
                        Toggle(isOn: member(tag.id, in: $tags)) { Text(verbatim: tag.name) }
                    }
                } header: {
                    Text.shell("Tags")
                }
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

        private func fill() {
            guard let original, name.isEmpty else {
                // A new challenge starts on the day of the book, which is the reference day in the example book.
                if currency == nil, let referenceDate {
                    start = referenceDate
                    end = referenceDate.addingTimeInterval(29 * 86_400)
                }
                currency = currency ?? currencies.first
                return
            }
            name = original.name
            start = NativeFinancialDay.display(original.period.start) ?? start
            end = NativeFinancialDay.display(original.period.end) ?? end
            categories = original.categories; payees = original.payees; tags = original.tags
            currency = original.allowance.currency
            allowance = LocalizedMoneyInput.text(original.allowance, locale: locale)
        }

        private func save() async {
            guard let currency, let first = NativeFinancialDay.from(start), let last = NativeFinancialDay.from(end),
                let money = try? LocalizedMoneyInput.parse(allowance, currency: currency, locale: locale)
            else { failed = true; return }
            let saved = await session.update { book in
                let challenge = try NativeSpendingChallenge(
                    id: original?.id ?? UUID(), name: name, period: .init(start: first, end: last),
                    categories: categories, payees: payees, tags: tags, allowance: money)
                if let index = book.challenges.firstIndex(where: { $0.id == challenge.id }) {
                    book.challenges[index] = challenge
                } else {
                    book.challenges.append(challenge)
                }
            }
            if saved { dismiss() } else { failed = true }
        }
    }
#endif
