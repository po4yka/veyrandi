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
        @State private var threshold = ""
        @State private var pay = ""

        var body: some View {
            List {
                Section {
                    if groups.isEmpty { Text.shell("Answer a few Worth it? questions to see patterns.") }
                    ForEach(Array(groups.enumerated()), id: \.offset) { _, group in
                        LabeledContent {
                            figure(group)
                        } label: {
                            label(group.key)
                        }
                    }
                } header: {
                    Text.shell("Not worth it, by group")
                } footer: {
                    Text.shell("A rate shows from 5 answers. A deleted record leaves every group.")
                }
                smallSection
                settingsSection
            }
            .navigationTitle(Text.shell("Spending patterns"))
            .toolbarTitleDisplayMode(.inline)
            .onAppear {
                threshold = session.book.settings.smallPurchaseThreshold?.amount.canonicalString ?? ""
                pay = session.book.settings.payPerHour?.amount.canonicalString ?? ""
            }
        }

        private var text: NativePurchaseText { .init(locale: locale, hidden: hidden) }

        private var groups: [NativePatternGroup] {
            guard let book = ledger.book else { return [] }
            return NativePurchasePatterns.groups(ledger: book, book: session.book)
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

        private func smallLine(_ limit: Money) -> NativeSmallPurchases? {
            guard let book = ledger.book, let today = NativeFinancialDay.current(referenceDate) else { return nil }
            return try? NativePurchasePatterns.small(ledger: book, threshold: limit, today: today)
        }

        @ViewBuilder private var smallSection: some View {
            if let limit = session.book.settings.smallPurchaseThreshold, let line = smallLine(limit) {
                Section {
                    if hidden {
                        Text.shell("Purchases: \(line.count)")
                    } else {
                        Text.shell(
                            "Purchases below \(text.money(limit)) this month: \(line.count), \(text.money(line.total))"
                        )
                    }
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
