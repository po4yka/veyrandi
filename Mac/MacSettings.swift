import AppKit
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

enum MacSettingsTab: Hashable {
    case general, space, currencies, notifications, sync, backup, connections
}

struct MacSettingsRequest: Equatable {
    let tab: MacSettingsTab
    var rate: Currency?
}

struct MacSettings: View {
    @Environment(\.locale) private var locale
    let ledger: MacLedger
    @Binding var hidden: Bool
    @Binding var mask: Bool
    @State private var active = false
    @State private var tab = MacSettingsTab.general
    @State private var rate: Currency?
    @State private var visit = UUID()

    var body: some View {
        TabView(selection: $tab) {
            Tab("General", systemImage: "gearshape", value: MacSettingsTab.general) {
                page { MacDisplaySettings(ledger: ledger, general: MacGeneralSettings(ledger: ledger, mask: $mask)) }
            }
            Tab("Space", systemImage: "square.stack", value: MacSettingsTab.space) {
                page { MacSpaceSettings(ledger: ledger, mask: mask) }
            }
            Tab("Currencies", systemImage: "dollarsign.arrow.circlepath", value: MacSettingsTab.currencies) {
                page { MacRateSettings(ledger: ledger, source: rate) }
            }
            Tab("Notifications", systemImage: "bell", value: MacSettingsTab.notifications) {
                page { MacNotificationSettings(ledger: ledger) }
            }
            Tab("iCloud sync", systemImage: "icloud", value: MacSettingsTab.sync) {
                page { MacBookSyncView(ledger: ledger, covered: hidden).accessibilityIdentifier("syncSettings") }
            }
            Tab("Backup", systemImage: "externaldrive", value: MacSettingsTab.backup) {
                page {
                    if mask {
                        ContentUnavailableView {
                            Label("Amounts hidden", systemImage: "eye.slash")
                        } actions: {
                            Button("Show amounts") { mask = false }
                        }
                    } else {
                        MacTransferPanel(ledger: ledger, inline: true).accessibilityIdentifier("bookTransfer")
                    }
                }
            }
            Tab("Connections", systemImage: "link", value: MacSettingsTab.connections) {
                page { MacAgentAccessView(ledger: ledger, connections: MacConnectionSettings()) }
            }
        }
        .frame(minWidth: 540, idealWidth: 600, minHeight: 460, idealHeight: 580)
        .onAppear { active = NSApp.isActive }
        .onDisappear {
            tab = .general
            rate = nil
            visit = UUID()
        }
        .onChange(of: ledger.syncPanel, initial: true) { _, requested in
            if requested != nil {
                tab = .sync
                ledger.syncPanel = nil
            }
        }
        .onChange(of: ledger.settingsRequest, initial: true) { _, request in
            guard let request else { return }
            rate = request.rate
            tab = request.tab
            ledger.settingsRequest = nil
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            active = true
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.willResignActiveNotification)) { _ in
            active = false
        }
        .task { await ledger.open() }
    }

    private func page(@ViewBuilder _ content: () -> some View) -> some View {
        ZStack {
            Lumen.page
            content()
                .id(ledger.read?.basis.storeID).id(visit)
                .disabled(hidden).opacity(hidden ? 0 : 1).accessibilityHidden(hidden)
            if hidden {
                VStack(spacing: 12) {
                    Label("Veyrandi", systemImage: "eye.slash")
                    if active {
                        Button("Show book") {
                            Task {
                                if await MacOwnerCheck.passes("show the book", in: locale) { hidden = false }
                            }
                        }
                    }
                }
            }
        }
    }
}

private struct MacGeneralSettings: View {
    let ledger: MacLedger
    @Binding var mask: Bool
    @State private var lifeTime = false
    @AppStorage(VeyrandiMacApp.setting("macMenuSummary")) private var menuSummary = false
    @AppStorage(VeyrandiMacApp.setting("macWidgets")) private var widgets = false

    var body: some View {
        Section {
            Toggle("Hide amounts", isOn: $mask)
            Toggle("Show summary in menu bar", isOn: $menuSummary)
            MacQuickEntryField()
            if MacWidgetPublisher.liveContainer != nil {
                Toggle("Show the current book in widgets", isOn: $widgets)
                if widgets {
                    Text("Widgets can show names and amounts on the desktop. Hide amounts to mask them.")
                        .foregroundStyle(.secondary).font(Font.allo(.footnote))
                }
            }
            if ledger.isPersonalBook { Button("Life-time estimate") { lifeTime = true } }
        }
        .sheet(isPresented: $lifeTime) {
            MacTimeSettings(root: ledger.store?.root, show: ledger.showDayCount) { lifeTime = false }
                .frame(minWidth: 480, minHeight: 420).modifier(MacSheetPrivacy())
        }
    }
}

private struct MacConnectionSettings: View {
    @AppStorage(VeyrandiMacApp.setting("macSpotlight")) private var spotlight = false
    @AppStorage(VeyrandiMacApp.setting("macShortcuts")) private var shortcuts = false

    var body: some View {
        if MacShortcutPublisher.isAvailable {
            Section {
                Toggle("Show app sections in Spotlight", isOn: $spotlight)
                Toggle("Allow Shortcuts to use the open book", isOn: $shortcuts)
                Text("Shortcuts can read names and amounts and prepare drafts. You save them in Veyrandi.")
                    .font(Font.allo(.footnote)).foregroundStyle(.secondary)
            }
        }
    }
}

private struct MacSpaceSettings: View {
    let ledger: MacLedger
    let mask: Bool
    @State private var defaults: NativeEntryDefaults?
    @State private var failed = false
    @State private var name = ""
    @State private var renaming = false
    @State private var catalog = false

    var body: some View {
        Form {
            if let book = ledger.read?.ledger {
                spaces(book)
                Section("You in this space") {
                    defaultAccount(book)
                    Button("Templates and categories…") { catalog = true }.disabled(!ledger.canSave || mask)
                }
            } else {
                ProgressView()
            }
            if failed {
                Text("Could not save. Check the book and try again.")
                Button("Retry") { Task { await load() } }
            }
        }
        .formStyle(.grouped).scrollContentBackground(.hidden)
        .task(id: ledger.read?.basis.storeID) { await load() }
        .sheet(isPresented: $catalog) {
            MacCatalog(ledger: ledger, use: nil) { catalog = false }
                .frame(minWidth: 650, idealWidth: 790, minHeight: 460, idealHeight: 580)
                .modifier(MacSheetPrivacy())
        }
    }

    private func spaces(_ book: LedgerBook) -> some View {
        Section {
            Picker(
                "Space",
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
    let source: Currency?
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
        }.formStyle(.grouped).scrollContentBackground(.hidden)
            .onChange(of: source, initial: true) { _, currency in
                guard let currency else { return }
                from = currency.code
                if let target = ledger.currencies?.reportingCurrency, target != currency { destination = target.code }
            }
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
