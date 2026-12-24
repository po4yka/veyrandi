import AppKit
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacSettings: View {
    @Environment(\.locale) private var locale
    let ledger: MacLedger
    @Binding var hidden: Bool
    @Binding var mask: Bool
    @State private var active = false
    @State private var page = Page.home

    private enum Page { case home, sync, agents, rates, catalog, timeEstimate, display, notifications }
    private var covered: Bool { hidden }

    var body: some View {
        ZStack {
            Lumen.page
            Group {
                switch page {
                case .home:
                    MacPreferences(
                        ledger: ledger, mask: $mask, sync: { page = .sync },
                        agents: { page = .agents }, rates: { page = .rates }, catalog: { page = .catalog },
                        timeEstimate: { page = .timeEstimate }, display: { page = .display },
                        notifications: { page = .notifications })
                case .notifications:
                    MacNotificationSettings(ledger: ledger) { page = .home }
                case .display:
                    MacDisplaySettings(ledger: ledger) { page = .home }
                case .timeEstimate:
                    MacTimeSettings(root: ledger.store?.root, show: ledger.showDayCount) { page = .home }
                case .catalog:
                    MacCatalog(ledger: ledger, use: nil) { page = .home }
                case .sync:
                    MacBookSyncView(ledger: ledger, covered: covered) { page = .home }
                        .accessibilityIdentifier("syncSettings")
                case .agents:
                    MacAgentAccessView(ledger: ledger) { page = .home }
                case .rates:
                    MacRateSettings(ledger: ledger) { page = .home }
                }
            }
            .id(ledger.read?.basis.storeID)
            .disabled(covered).opacity(covered ? 0 : 1).accessibilityHidden(covered)
            if covered {
                VStack(spacing: 12) {
                    Label("Veyrandi", systemImage: "eye.slash")
                    if active && hidden {
                        Button("Show book") {
                            Task {
                                if await MacOwnerCheck.passes("show the book", in: locale) { hidden = false }
                            }
                        }
                    }
                }
            }
        }
        .frame(
            minWidth: page == .catalog ? 650 : 500, idealWidth: page == .catalog ? 790 : 560, minHeight: 460,
            idealHeight: 580
        )
        .onAppear { active = NSApp.isActive }
        .onChange(of: ledger.syncPanel, initial: true) { _, requested in
            if requested != nil {
                page = .sync
                ledger.syncPanel = nil
            }
        }
        .onDisappear { page = .home }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            active = true
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.willResignActiveNotification)) { _ in
            active = false
        }
        .task { await ledger.open() }
    }
}

private struct MacPreferences: View {
    let ledger: MacLedger
    @Binding var mask: Bool
    let sync: () -> Void
    let agents: () -> Void
    let rates: () -> Void
    let catalog: () -> Void
    let timeEstimate: () -> Void
    let display: () -> Void
    let notifications: () -> Void
    @State private var defaults: NativeEntryDefaults?
    @State private var failed = false
    @State private var name = ""
    @State private var renaming = false
    @AppStorage(VeyrandiMacApp.setting("macMenuSummary")) private var menuSummary = false

    @AppStorage(VeyrandiMacApp.setting("macSpotlight")) private var spotlight = false
    @AppStorage(VeyrandiMacApp.setting("macShortcuts")) private var shortcuts = false
    @AppStorage(VeyrandiMacApp.setting("macWidgets")) private var widgets = false

    var body: some View {
        Form {
            if let book = ledger.read?.ledger {
                spaces(book)
                Toggle("Hide amounts", isOn: $mask)
                Section("You in this space") {
                    defaultAccount(book)
                    Button("Templates and categories…", action: catalog).disabled(!ledger.canSave || mask)
                }
            }
            Section("You across all spaces") {
                Button("Sync and backup", action: sync)
                Button("Appearance and language", action: display).accessibilityIdentifier("displaySettings")
                Button("Notifications", action: notifications).disabled(!ledger.reminders.available)
                Toggle("Show summary in menu bar", isOn: $menuSummary)
                MacQuickEntryField()
                if MacWidgetPublisher.liveContainer != nil {
                    Toggle("Show the current book in widgets", isOn: $widgets)
                    if widgets {
                        Text("Widgets can show names and amounts on the desktop. Hide amounts to mask them.")
                            .foregroundStyle(.secondary).font(Font.allo(.footnote))
                    }
                }
                Button("Currencies and rates", action: rates)
                if ledger.isPersonalBook { Button("Life-time estimate", action: timeEstimate) }
            }
            Section("Connections") {
                if MacShortcutPublisher.isAvailable {
                    Toggle("Show app sections in Spotlight", isOn: $spotlight)
                    Toggle("Allow Shortcuts to use the open book", isOn: $shortcuts)
                    Text("Shortcuts can read names and amounts and prepare drafts. You save them in Veyrandi.")
                        .font(Font.allo(.footnote)).foregroundStyle(.secondary)
                }
                Button("Agent access", action: agents)
            }
            if failed {
                Text("Could not save. Check the book and try again.")
                Button("Retry") { Task { await load() } }
            }
        }
        .formStyle(.grouped).scrollContentBackground(.hidden)
        .task(id: ledger.read?.basis.storeID) { await load() }
    }

    private func spaces(_ book: LedgerBook) -> some View {
        Section {
            Picker(
                "Book",
                selection: Binding(
                    get: { book.spaceID }, set: { id in Task { await ledger.select(id) } })
            ) {
                ForEach(ledger.books, id: \.spaceID) { Text(verbatim: $0.name).tag($0.spaceID) }
            }
            if let current = ledger.books.first(where: { $0.spaceID == book.spaceID }),
                case .restored = current.location
            {
                Picker("Action", selection: $renaming) {
                    Text("New space").tag(false)
                    Text("Rename space").tag(true)
                }.pickerStyle(.segmented)
            }
            HStack {
                TextField("Name", text: $name)
                Button(renaming ? LocalizedStringKey("Rename space") : "New space") {
                    let next = name.trimmingCharacters(in: .whitespacesAndNewlines)
                    Task {
                        failed = !(await ledger.changeSpace(name: next, rename: renaming, space: book.spaceID))
                        if !failed { name = "" }
                    }
                }.disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }.disabled(ledger.changingBook || ledger.retentionUnknown || ledger.pendingEntry != nil)
    }

    @ViewBuilder private func defaultAccount(_ book: LedgerBook) -> some View {
        if let defaults {
            let selected = defaults.defaultUnits.first { $0.spaceID == book.spaceID }?.id
            let names = MacJournalNames(book)
            Picker(
                "Default account",
                selection: Binding(
                    get: { selected },
                    set: { unit in
                        Task {
                            guard let store = ledger.session?.entryDefaultsStore else { return }
                            do {
                                let next = try defaults.selecting(
                                    unit.map { .init(spaceID: book.spaceID, id: $0) }, in: book)
                                self.defaults = try await store.save(next, expectedRevision: defaults.revision)
                                failed = false
                            } catch { failed = true }
                        }
                    })
            ) {
                Text("None").tag(Optional<EntityID<AccountUnit>>.none)
                ForEach(
                    book.units.filter { unit in
                        unit.metadata.state.isActive
                            && book.accounts.contains {
                                $0.id == unit.account.id && $0.metadata.state.isActive
                            }
                    }, id: \.id
                ) { unit in
                    Text(verbatim: (names.accounts[unit.id] ?? "") + " · " + unit.currency.code).tag(Optional(unit.id))
                }
            }
        }
    }

    private func load() async {
        do {
            defaults = try await ledger.session?.entryDefaults()
            failed = false
        } catch { failed = true }
    }
}

private struct MacRateSettings: View {
    let ledger: MacLedger
    let close: () -> Void
    @Environment(\.amountsHidden) private var hidden
    @Environment(\.locale) private var locale
    @State private var from = "USD"
    @State private var destination = "EUR"
    @State private var day = Date()
    @State private var rate = ""
    @State private var failed = false

    private var previous: ExchangeRateBasis? {
        ledger.currencies?.activeRates.first {
            $0.provenance.manualOverride && $0.pair.source.code == from && $0.pair.destination.code == destination
                && $0.provenance.date == MacFinancialDateText.localDay(day)
        }
    }

    var body: some View {
        Form {
            if let session = ledger.currencySession { MacCurrencySettings(session: session) }
            if let code = ledger.currencies?.reportingCurrency?.code
                ?? ledger.read?.ledger.units.first?.currency.code
            {
                Section("Reporting currency") {
                    currency(
                        "Currency",
                        Binding(
                            get: { code },
                            set: { value in
                                if let next = Currency(isoCode: value) { Task { await ledger.chooseCurrency(next) } }
                            }))
                }
            }
            if !hidden {
                Section("Exchange rate") {
                    currency("From", $from)
                    currency("To", $destination)
                    DatePicker("Date", selection: $day, displayedComponents: .date)
                    TextField("Exchange rate", text: $rate)
                    Button(previous == nil ? LocalizedStringKey("Save") : "Replace rate") { save() }
                        .disabled(from == destination || NativeEntryRateInput.value(rate, locale: locale) == nil)
                }
                ForEach(ledger.currencies?.activeRates ?? [], id: \.id) { value in
                    HStack {
                        let (source, target) = (value.pair.source.code, value.pair.destination.code)
                        Text(verbatim: [source, target].joinedByArrow(in: locale))
                            .accessibilityLabel(Text("Rate from \(source) to \(target)"))
                        MacFinancialDateText(day: value.provenance.date)
                        Spacer()
                        Text(value.rate.decimalValue, format: .number.precision(.fractionLength(0...20)))
                    }
                }
            }
            if failed || ledger.currencyFailed {
                Text("Could not save. Check the book and try again.")
                Button("Retry") { Task { await ledger.loadCurrencies() } }
            }
            Button("Done", action: close).keyboardShortcut(.cancelAction)
        }.formStyle(.grouped).scrollContentBackground(.hidden)
    }

    private func currency(_ label: LocalizedStringKey, _ binding: Binding<String>) -> some View {
        Picker(label, selection: binding) {
            ForEach(Currency.supportedCodes, id: \.self) { Text(verbatim: $0).tag($0) }
        }
    }

    private func save() {
        guard let date = MacFinancialDateText.localDay(day) else { return }
        do {
            let basis = try ExchangeRateBasis.manual(
                pair: .init(source: Currency(code: from), destination: Currency(code: destination)),
                rate: NativeEntryRateInput.parse(rate, locale: locale), date: date, observedAt: Date(), id: .init())
            let fact = try NativeManualRateFact(basis: basis, replacesID: previous?.id)
            Task {
                failed = !(await ledger.saveRate(fact))
                if !failed { rate = "" }
            }
        } catch { failed = true }
    }
}
