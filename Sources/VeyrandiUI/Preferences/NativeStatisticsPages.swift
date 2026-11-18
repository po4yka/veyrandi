#if os(iOS)
    public import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    private struct NativeStatisticsSessionKey: EnvironmentKey {
        static let defaultValue: NativeStatisticsSession? = nil
    }

    public extension EnvironmentValues {
        var nativeStatisticsSession: NativeStatisticsSession? {
            get { self[NativeStatisticsSessionKey.self] }
            set { self[NativeStatisticsSessionKey.self] = newValue }
        }
    }

    public extension View {
        @MainActor
        func nativeStatistics(_ session: NativeStatisticsSession?) -> some View {
            environment(\.nativeStatisticsSession, session)
        }
    }

    extension NativeStatisticalSource {
        /// The name of the office in the interface language.
        @MainActor var localizedPublisher: String {
            String(localized: String.LocalizationValue(publisher), bundle: VeyrandiTypography.localizationBundle)
        }
    }

    /// Settings › Privacy › Personal facts › Sources. Each office is off until the person accepts its disclosure;
    /// a request then goes only to that office.
    struct NativeStatisticalSourcesPage: View {
        @Environment(\.nativeStatisticsSession) private var session
        @State private var pending: (source: NativeStatisticalSource, geography: String)?

        var body: some View {
            Form {
                if let session, let value = session.value {
                    ForEach(NativeStatisticalSource.allCases, id: \.self) { source in
                        section(source, state: value.state(source), session: session)
                    }
                }
            }
            .navigationTitle(Text.shell("Sources"))
            .toolbarTitleDisplayMode(.inline)
            .confirmationDialog(
                Text.shell(pending.map { "Turn on \($0.source.localizedPublisher)?" } ?? ""),
                isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }),
                titleVisibility: .visible
            ) {
                Button {
                    guard let pending else { return }
                    self.pending = nil
                    Task { await session?.turnOn(pending.source, geography: pending.geography) }
                } label: {
                    Text.shell("Turn on")
                }
                .accessibilityIdentifier("native.statistics.confirm")
            } message: {
                if let pending {
                    Text.shell(
                        """
                        Once a day, Veyrandi asks \(pending.source.host) for its published income table. The office \
                        sees your IP address, the app and system version and the time. Your income and records are \
                        not sent.
                        """)
                }
            }
        }

        @ViewBuilder
        private func section(
            _ source: NativeStatisticalSource, state: NativeStatisticsSourceState?, session: NativeStatisticsSession
        ) -> some View {
            Section {
                Toggle(
                    isOn: Binding(
                        get: { state != nil },
                        set: { isOn in
                            if isOn {
                                pending = (source, source.geographies[0])
                            } else {
                                Task { await session.turnOff(source) }
                            }
                        })
                ) {
                    Text(verbatim: source.localizedPublisher)
                }
                .disabled(!source.hasChannel || session.isSaving)
                .accessibilityIdentifier("native.statistics.\(source.rawValue)")
                if let state {
                    details(source, state: state, session: session)
                }
            } footer: {
                if !source.hasChannel {
                    Text.shell("Not available yet: this office has no table that the app can read.")
                } else if let url = source.attributionURL {
                    Link(destination: url) { Text.shell("Source: \(source.localizedPublisher)") }.font(.footnote)
                }
            }
        }

        @ViewBuilder
        private func details(
            _ source: NativeStatisticalSource, state: NativeStatisticsSourceState, session: NativeStatisticsSession
        ) -> some View {
            if source.geographies.count > 1 {
                Picker(
                    selection: Binding(
                        get: { state.geography },
                        set: { area in Task { await session.turnOn(source, geography: area) } })
                ) {
                    ForEach(source.geographies, id: \.self) { Text(verbatim: area($0)).tag($0) }
                } label: {
                    Text.shell("Area")
                }
                .accessibilityIdentifier("native.statistics.\(source.rawValue).area")
            }
            if let table = state.table {
                LabeledContent {
                    Text(verbatim: String(table.year)).monospacedDigit()
                } label: {
                    Text.shell("Year of the data")
                }
                .accessibilityIdentifier("native.statistics.\(source.rawValue).year")
            }
            if session.readFailures.contains(source) {
                Text.shell("The office could not be reached. The last table stays in use.")
                    .accessibilityIdentifier("native.statistics.\(source.rawValue).failure")
            }
            Button {
                Task { await session.refresh(source) }
            } label: {
                Text.shell("Update now")
            }
            .disabled(session.isSaving || session.reading.contains(source))
        }

        /// The name of an area in the current language; the EU aggregate has its own name.
        private func area(_ code: String) -> String {
            if code == "EU27_2020" {
                return String(localized: "European Union", bundle: VeyrandiTypography.localizationBundle)
            }
            let region = code == "EL" ? "GR" : code
            return Locale.current.localizedString(forRegionCode: region) ?? code
        }
    }

    /// Settings › Privacy › Personal facts › Income comparison. The inputs stay on this device.
    struct NativeIncomeComparisonPage: View {
        @Environment(\.nativeStatisticsSession) private var session
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @FocusState private var focused: Bool
        /// In hidden mode the stored income is not shown; a value that the person types now is.
        @State private var typedWhileFocused = false
        @State private var income = ""
        @State private var currency: Currency = .eur
        @State private var adults = 1
        @State private var children = 0
        @State private var loaded = false

        var body: some View {
            Form {
                if let session, let value = session.value {
                    inputs(value)
                    facts(value, session: session)
                }
            }
            .navigationTitle(Text.shell("Income comparison"))
            .toolbarTitleDisplayMode(.inline)
            .onAppear(perform: fill)
        }

        private func inputs(_ value: NativeStatisticsPreferences) -> some View {
            Section {
                TextField(
                    text: Binding(
                        get: { hidden && !(focused && typedWhileFocused) ? "" : income },
                        set: {
                            income = $0; typedWhileFocused = true
                        })
                ) { Text.shell("Household income a month, after tax") }
                .keyboardType(.decimalPad)
                .focused($focused)
                .accessibilityIdentifier("native.statistics.income")
                .accessibilityValue(
                    hidden && !(focused && typedWhileFocused)
                        ? Text.shell("Amounts are hidden") : Text(verbatim: income)
                )
                .onChange(of: focused) { _, active in if !active { typedWhileFocused = false } }
                .onChange(of: hidden) { _, _ in typedWhileFocused = false }
                Picker(selection: $currency) {
                    ForEach([Currency.eur, .gel, .rub], id: \.code) { Text(verbatim: $0.code).tag($0) }
                } label: {
                    Text.shell("Currency")
                }
                .accessibilityIdentifier("native.statistics.currency")
                Stepper(value: $adults, in: 1...20) { Text.shell("People of 14 and over: \(adults)") }
                Stepper(value: $children, in: 0...20) { Text.shell("Children under 14: \(children)") }
                Button {
                    Task { await session?.saveProfile(profile) }
                } label: {
                    Text.shell("Save")
                }
                .disabled(profile == nil || profile == value.profile || session?.isSaving == true)
                .accessibilityIdentifier("native.statistics.saveProfile")
            } footer: {
                Text.shell("A source in another currency compares nothing. The income stays on this device.")
            }
        }

        @ViewBuilder
        private func facts(_ value: NativeStatisticsPreferences, session: NativeStatisticsSession) -> some View {
            let facts = (try? value.currentFacts()) ?? []
            let otherCurrency = value.sources.filter {
                $0.source.currency != value.profile?.monthlyHouseholdIncome.currency
            }
            Section {
                if value.sources.isEmpty {
                    NavigationLink {
                        NativeStatisticalSourcesPage()
                    } label: {
                        Text.shell("Turn on a source")
                    }
                } else if value.profile == nil {
                    Text.shell("Not available: Enter your household income")
                } else if facts.isEmpty {
                    Text.shell("Not available: No table from the sources yet")
                }
                ForEach(otherCurrency, id: \.source) { state in
                    if value.profile != nil {
                        otherCurrencyLine(state).foregroundStyle(.secondary)
                    }
                }
                ForEach(Array(facts.enumerated()), id: \.offset) { _, item in
                    VStack(alignment: .leading, spacing: 4) {
                        NativeIncomeFactText(fact: item.fact, table: item.table)
                        Text(verbatim: "\(item.table.source.localizedPublisher), \(item.table.year)")
                            .font(.footnote).foregroundStyle(.secondary)
                        Button {
                            Task { await session.retain(item.fact, from: item.table) }
                        } label: {
                            Text.shell("Save this fact")
                        }
                        .buttonStyle(.borderless)
                        .accessibilityIdentifier("native.statistics.retain.\(item.table.source.rawValue)")
                    }
                    .accessibilityIdentifier("native.statistics.fact.\(item.table.source.rawValue)")
                }
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    Text.shell("A comparison with published tables, not a score.")
                    // Eurostat reuse terms: a computed figure says so and carries the disclaimer.
                    if facts.contains(where: { $0.table.source == .eurostat }) {
                        eurostatDisclaimer
                    }
                }
            }
        }

        private func otherCurrencyLine(_ state: NativeStatisticsSourceState) -> Text {
            Text.shell(
                "\(state.source.localizedPublisher): Not available: its table is in \(state.source.currency.code)"
            )
        }

        private var eurostatDisclaimer: Text {
            Text.shell("Veyrandi computed the band from Eurostat data. Eurostat is not responsible for this result.")
        }

        private var profile: NativeIncomeProfile? {
            guard let money = try? LocalizedMoneyInput.parse(income, currency: currency, locale: locale) else {
                return nil
            }
            return try? NativeIncomeProfile(monthlyHouseholdIncome: money, adults: adults, children: children)
        }

        private func fill() {
            guard !loaded, let value = session?.value else { return }
            guard let profile = value.profile else {
                currency = value.sources.first?.source.currency ?? .eur
                return
            }
            loaded = true
            income = profile.monthlyHouseholdIncome.amount.canonicalString
            currency = profile.monthlyHouseholdIncome.currency
            adults = profile.adults; children = profile.children
        }
    }

    /// Settings › Privacy › Personal facts › Saved facts: dated snapshots, each with its source and year. A newer
    /// release, another area, or a source that is off marks a fact as old.
    struct NativeRetainedFactsPage: View {
        @Environment(\.nativeStatisticsSession) private var session

        var body: some View {
            List {
                if let session, let value = session.value {
                    if value.facts.isEmpty { Text.shell("No saved facts") }
                    ForEach(value.facts.sorted { $0.savedAt > $1.savedAt }) { fact in
                        VStack(alignment: .leading, spacing: 4) {
                            NativeIncomeFactText(fact: fact.fact, source: fact.source, geography: fact.geography)
                            Text(verbatim: "\(fact.source.localizedPublisher), \(fact.year)")
                                .font(.footnote).foregroundStyle(.secondary)
                            Text.shell("Saved \(fact.savedAt.formatted(date: .abbreviated, time: .omitted))")
                                .font(.footnote).foregroundStyle(.secondary)
                            if value.isOld(fact) {
                                Text.shell("The source has changed since this fact was saved.")
                                    .font(.footnote)
                                    .accessibilityIdentifier("native.statistics.saved.old")
                            }
                        }
                        .swipeActions {
                            Button(role: .destructive) {
                                Task { await session.remove(fact) }
                            } label: {
                                Text.shell("Delete")
                            }
                        }
                        .accessibilityIdentifier("native.statistics.saved.\(fact.id.uuidString)")
                    }
                }
            }
            .navigationTitle(Text.shell("Saved facts"))
            .toolbarTitleDisplayMode(.inline)
        }
    }

    /// The sentence of one income fact: a share band or a ratio to the average.
    struct NativeIncomeFactText: View {
        let fact: NativeIncomeFact
        let source: NativeStatisticalSource
        let geography: String
        @Environment(\.locale) private var locale

        init(fact: NativeIncomeFact, table: NativeStatisticalTable) {
            self.fact = fact; source = table.source; geography = table.geography
        }

        init(fact: NativeIncomeFact, source: NativeStatisticalSource, geography: String) {
            self.fact = fact; self.source = source; self.geography = geography
        }

        var body: some View {
            switch fact {
            case .lowerIncomeShare(let lower, let upper) where lower == upper:
                Text.shell("About \(lower)% of people have a lower income")
            case .lowerIncomeShare(let lower, let upper):
                Text.shell("\(lower)% to \(upper)% of people have a lower income")
            case .timesAverage(let ratio):
                Text.shell(
                    "Income per person: \(NativeOverviewInputText.number(ratio, locale: locale)) times the average")
            }
        }
    }
#endif
