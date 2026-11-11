#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Spending patterns (F-264): facts about the "Worth it?" answers, not causes, scores, or advice. A rate needs
    /// five answers. Small purchases are a count and a total.
    struct NativePurchasePatternsPage: View {
        let session: NativePurchaseSession
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeCurrencySession) private var currencySession
        @Environment(\.nativeLifeSession) private var life
        @State private var threshold = ""
        @State private var pay = ""

        var body: some View {
            List {
                leadSection
                groupsSection
                smallSection
                settingsSection
                tiersSection
            }
            .navigationTitle(Text.shell("Spending patterns"))
            .toolbarTitleDisplayMode(.inline)
            .onAppear {
                threshold = session.book.settings.smallPurchaseThreshold?.amount.canonicalString ?? ""
                pay = session.book.settings.payPerHour?.amount.canonicalString ?? ""
            }
        }

        @ViewBuilder private var leadSection: some View {
            if let lead = leading {
                Section {
                    NavigationLink {
                        NativeOverviewSourceRecords(eventIDs: Set(lead.records), title: "Answered purchases")
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            label(lead.key).font(.headline)
                            Text.shell("\(lead.notWorthIt) of \(lead.answered) purchases were marked not worth it")
                                .foregroundStyle(.secondary)
                        }
                    }
                    .accessibilityIdentifier("native.purchases.patterns.insight")
                }
            }
        }

        @ViewBuilder private var groupsSection: some View {
            Section {
                if groups.isEmpty { Text.shell("Answer a few Worth it? questions to see patterns.") }
                ForEach(Array(groups.enumerated()), id: \.offset) { index, group in
                    NavigationLink {
                        NativeOverviewSourceRecords(eventIDs: Set(group.records), title: "Answered purchases")
                    } label: {
                        LabeledContent {
                            figure(group)
                        } label: {
                            label(group.key)
                        }
                    }
                    .accessibilityIdentifier("native.purchases.patterns.group.\(index)")
                }
            } header: {
                Text.shell("Not worth it, by group")
            } footer: {
                Text.shell("A rate shows from 5 answers. A deleted record leaves every group.")
            }
        }

        @ViewBuilder private var tiersSection: some View {
            if let currency = currencySession?.value?.reportingCurrency
                ?? ledger.book?.units.first(where: { $0.metadata.state.isActive })?.currency
            {
                Section {
                    NavigationLink {
                        NativeWaitTiersPage(session: session, currency: currency)
                    } label: {
                        Text.shell("Wait by price")
                    }
                    .accessibilityIdentifier("native.purchases.tiers")
                }
            }
        }

        private var text: NativePurchaseText { .init(locale: locale, hidden: hidden) }

        private var groups: [NativePatternGroup] {
            guard let book = ledger.book else { return [] }
            return NativePurchasePatterns.groups(ledger: book, book: session.book)
        }

        /// The group with the highest rate of Not worth it, from five answers and above zero; ties keep the first.
        private var leading: NativePatternGroup? {
            groups.filter { ($0.percent ?? 0) > 0 }.max { ($0.percent ?? 0) < ($1.percent ?? 0) }
        }

        private func figure(_ group: NativePatternGroup) -> Text {
            if let percent = group.percent {
                return Text.shell("Not worth it: \(group.notWorthIt) of \(group.answered) (\(percent)%)")
            }
            return Text.shell("Answers: \(group.answered) of 5")
        }

        private func label(_ key: NativePatternKey) -> Text {
            switch key {
            case .category(let name?): Text(verbatim: name)
            case .category(nil): Text.shell("No category")
            case .payee(let name?): Text(verbatim: name)
            case .payee(nil): Text.shell("No payee")
            case .weekday(let index):
                Text(verbatim: Calendar.current.standaloneWeekdaySymbols[(index + 1) % 7])
            case .timeBand(let band):
                Text(verbatim: ["06:00–12:00", "12:00–18:00", "18:00–22:00", "22:00–06:00"][band])
            default: incomeLabel(key)
            }
        }

        private func incomeLabel(_ key: NativePatternKey) -> Text {
            switch key {
            case .noTime: Text.shell("No time")
            case .afterIncome(0): Text.shell("0–2 days after income")
            case .afterIncome(1): Text.shell("3–7 days after income")
            case .afterIncome: Text.shell("8 or more days after income")
            default: Text.shell("No income before")
            }
        }
    }

    extension NativePurchasePatternsPage {
        private func smallLine(_ limit: Money) -> NativeSmallPurchases? {
            guard let book = ledger.book, let today = NativeFinancialDay.current(referenceDate) else { return nil }
            return try? NativePurchasePatterns.small(ledger: book, threshold: limit, today: today)
        }

        private func smallLabel(_ limit: Money, _ line: NativeSmallPurchases) -> Text {
            Text.shell(
                "Purchases below \(text.money(limit)) this month: \(line.count), \(text.money(line.total))"
            )
        }

        @ViewBuilder private var smallSection: some View {
            if let limit = session.book.settings.smallPurchaseThreshold, let line = smallLine(limit) {
                Section {
                    NavigationLink {
                        NativeOverviewSourceRecords(eventIDs: Set(line.records), title: "Small purchases")
                    } label: {
                        if hidden {
                            Text.shell("Purchases: \(line.count)")
                        } else {
                            smallLabel(limit, line)
                        }
                    }
                    .accessibilityIdentifier("native.purchases.patterns.small")
                } header: {
                    Text.shell("Small purchases")
                }
            }
        }

        private var settingsSection: some View {
            Section {
                ForEach(NativePurchaseCatalog.categories(ledger.book), id: \.id) { category in
                    Toggle(isOn: reviewed(category.id)) { Text(verbatim: category.name) }
                }
                if let jobs = life?.book?.jobs.filter({ !$0.archived }), !jobs.isEmpty {
                    Picker(selection: payJob) {
                        Text.shell("Typed rate").tag(EntityID<Job>?.none)
                        ForEach(jobs) { Text(verbatim: $0.name).tag(Optional($0.id)) }
                    } label: {
                        Text.shell("Pay basis")
                    }
                    .accessibilityIdentifier("native.purchases.payJob")
                }
                HStack {
                    TextField(text: $pay) { Text.shell("Net pay an hour") }
                        .keyboardType(.decimalPad)
                        .accessibilityIdentifier("native.purchases.payBasis")
                    Button {
                        Task { await savePay() }
                    } label: {
                        Text.shell("Save")
                    }
                    .buttonStyle(.borderless)
                }
                HStack {
                    TextField(text: $threshold) { Text.shell("Small purchase limit") }
                        .keyboardType(.decimalPad)
                    Button {
                        Task { await saveThreshold() }
                    } label: {
                        Text.shell("Save")
                    }
                    .buttonStyle(.borderless)
                }
            } header: {
                Text.shell("Review purchases of 50 or more in")
            }
        }

        /// The viewing person's job whose terms give the pay basis; nil uses the typed rate.
        private var payJob: Binding<EntityID<Job>?> {
            Binding(
                get: { session.book.settings.payJob },
                set: { value in Task { await session.update { $0.settings.payJob = value } } })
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

        /// The pay basis of the work-hours line of a purchase check, in the currency of the first account.
        private func savePay() async {
            let currency = ledger.book?.units.first(where: { $0.metadata.state.isActive })?.currency
            let value = currency.flatMap { try? LocalizedMoneyInput.parse(pay, currency: $0, locale: locale) }
            await session.update { book in
                book.settings.payPerHour = value.flatMap { $0.amount > .zero ? $0 : nil }
            }
        }

        private func saveThreshold() async {
            let currency = ledger.book?.units.first(where: { $0.metadata.state.isActive })?.currency
            let value = currency.flatMap { try? LocalizedMoneyInput.parse(threshold, currency: $0, locale: locale) }
            await session.update { book in
                book.settings.smallPurchaseThreshold = value.flatMap { $0.amount > .zero ? $0 : nil }
            }
        }
    }
#endif
