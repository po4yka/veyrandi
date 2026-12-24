#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePurchasePatternsPage: View {
        let session: NativePurchaseSession
        var report = false
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeCurrencySession) private var currencySession
        @Environment(\.nativeLifeSession) private var life
        @Figures private var figures
        @State private var threshold = ""
        @State private var pay = ""
        @State private var invalid: String?
        @State private var loaded = false

        var body: some View {
            LumenList {
                if !hidden {
                    leadSection
                    groupsSection
                }
                if report && hidden { Text.shell("Amounts are hidden") }
                if !report {
                    smallSection
                    settingsSection
                    tiersSection
                }
            }
            .navigationTitle(Text.shell(report ? "Purchase patterns" : "Spending patterns"))
            .toolbarTitleDisplayMode(.inline)
            .onAppear {
                guard !loaded else { return }
                loaded = true
                let settings = session.book.settings
                threshold = settings.smallPurchaseThreshold.map { LocalizedMoneyInput.text($0, locale: locale) } ?? ""
                pay = settings.payPerHour.map { LocalizedMoneyInput.text($0, locale: locale) } ?? ""
            }
        }

        @ViewBuilder private var leadSection: some View {
            if let lead = leading {
                Section {
                    NavigationLink {
                        NativeOverviewSourceRecords(eventIDs: Set(lead.records), title: "Answered purchases")
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            label(lead.key).font(Font.allo(.body, weight: .medium))
                            Text.shell("\(lead.notWorthIt) of \(lead.answered) purchases were marked not worth it")
                                .foregroundStyle(Lumen.secondaryInk)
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
                            figure(group).foregroundStyle(Lumen.secondaryInk)
                        } label: {
                            label(group.key)
                        }
                    }
                    .accessibilityIdentifier("native.purchases.patterns.group.\(index)")
                }
            } header: {
                Text.shell("Not worth it, by group").foregroundStyle(Lumen.secondaryInk)
            } footer: {
                if !groups.isEmpty {
                    Text.shell("A rate shows from 5 answers. A deleted record leaves every group.")
                        .foregroundStyle(Lumen.secondaryInk)
                }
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
            case .category(let name?): Text(verbatim: NativeNameMask.name(name, hidden: hidden))
            case .category(nil): Text.shell("No category")
            case .payee(let name?): Text(verbatim: NativeNameMask.name(name, hidden: hidden))
            case .payee(nil): Text.shell("No payee")
            case .weekday(let index):
                Text(verbatim: weekdaySymbols[(index + 1) % 7])
            case .timeBand(let band):
                Text(verbatim: ["06:00–12:00", "12:00–18:00", "18:00–22:00", "22:00–06:00"][band])
            default: incomeLabel(key)
            }
        }

        private var weekdaySymbols: [String] {
            var calendar = Calendar(identifier: .gregorian)
            calendar.locale = locale
            return calendar.standaloneWeekdaySymbols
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
            guard let book = ledger.book, let today = ledger.financialDay(referenceDate) else { return nil }
            return NativePurchasePatterns.smallIfAvailable(ledger: book, threshold: limit, today: today)
        }

        private func smallLabel(_ limit: Money, _ line: NativeSmallPurchases) -> Text {
            let time = figures.block({ basis in
                FigureBlock(entries: [
                    FigureEntry(
                        hours: basis.flow(line.parts).expense, money: ExactRational(line.total.amount), as: .cost,
                        estimated: false)
                ])
            })?.first?.shown
            return Text.shell(
                "Purchases below \(text.money(limit)) this month: \(line.count), \(time ?? text.money(line.total))"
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
                    Text.shell("Small purchases").foregroundStyle(Lumen.secondaryInk)
                }
            }
        }

        @ViewBuilder private var settingsSection: some View {
            let categories = NativePurchaseCatalog.categories(ledger.book)
            if !hidden, !categories.isEmpty {
                Section {
                    ForEach(categories, id: \.id) { category in
                        Toggle(isOn: reviewed(category.id)) { Text(verbatim: category.name) }
                    }
                } header: {
                    Text.shell("Review purchases of \(reviewMinimum) or more in").foregroundStyle(Lumen.secondaryInk)
                }
            }
            Section {
                if !hidden, let jobs = life?.book?.jobs.filter({ !$0.archived }), !jobs.isEmpty {
                    LumenPicker(selection: payJob) {
                        Text.shell("Typed rate").tag(EntityID<Job>?.none)
                        ForEach(jobs) { Text(verbatim: $0.name).tag(Optional($0.id)) }
                    } label: {
                        Text.shell("Rate from")
                    }
                    .accessibilityIdentifier("native.purchases.payJob")
                }
                amountRow(
                    "Hourly rate", text: $pay, key: \.payPerHour,
                    identifier: "native.purchases.payBasis", saveLabel: "Save hourly rate"
                )
                amountRow(
                    "Small purchase limit", text: $threshold, key: \.smallPurchaseThreshold,
                    identifier: "native.purchases.threshold", saveLabel: "Save small purchase limit"
                )
            }
        }

        private func amountRow(
            _ title: LocalizedStringKey, text: Binding<String>, key: WritableKeyPath<NativePurchaseSettings, Money?>,
            identifier: String,
            saveLabel: LocalizedStringKey
        ) -> some View {
            let current = session.book.settings[keyPath: key]
            let currency =
                current?.currency ?? ledger.book?.units.first(where: { $0.metadata.state.isActive })?.currency
            return VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text.shell(title)
                    Spacer()
                    Text(verbatim: currency?.code ?? "").foregroundStyle(Lumen.secondaryInk)
                        .accessibilityIdentifier(identifier + ".currency")
                }
                HStack {
                    NativePurchaseInputField(
                        label: title, value: text, identifier: identifier, showsLabel: true,
                        savedRevision: session.book.revision
                    )
                    .disabled(session.isSaving)
                    Button {
                        let setting = NativePurchaseAmountInput.setting(
                            text.wrappedValue, currency: currency, locale: locale)
                        guard setting != .invalid else { invalid = identifier; return }
                        invalid = nil
                        let value: Money? = if case .value(let money) = setting { money } else { nil }
                        Task {
                            if await session.update({ $0.settings[keyPath: key] = value }) {
                                text.wrappedValue = value.map { LocalizedMoneyInput.text($0, locale: locale) } ?? ""
                            }
                        }
                    } label: {
                        Text.shell("Save")
                    }
                    .disabled(
                        session.isSaving
                            || text.wrappedValue == (current.map { LocalizedMoneyInput.text($0, locale: locale) } ?? "")
                    )
                    .buttonStyle(.borderless)
                    .accessibilityLabel(Text.shell(saveLabel))
                    .accessibilityIdentifier(identifier + ".save")
                }
                if invalid == identifier { Text.shell("Enter a valid amount.").foregroundStyle(Lumen.secondaryInk) }
            }
        }

        private var reviewMinimum: String {
            NativePurchaseAmountInput.reviewMinimum(
                reportingCurrency: currencySession?.value?.reportingCurrency, locale: locale)
        }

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

    }
#endif
