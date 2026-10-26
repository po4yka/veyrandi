#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Entry preferences change only after an explicit, durable Save.
    struct NativeEntrySettings: View {
        enum Page { case mode, account(SpaceID) }
        let page: Page
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @State private var session: NativeEntrySettingsSession?
        @State private var mode = NativeEntryMode.chooseMethod
        @State private var selected: ScopedReference<AccountUnit>?
        @State private var initialized = false
        @State private var saved = false

        var body: some View {
            Section {
                switch page {
                case .mode: modePicker
                case .account: accountPicker
                }
                if case .account = page, hidden { revealAccountDetails }
                saveControls
            } header: {
                Text.shell(pageTitle).foregroundStyle(Color.primary)
                    .accessibilityIdentifier("native.settings.entry.header")
            }
            .disabled(session?.busy == true)
            .task { await load() }
        }

        private var modePicker: some View {
            Picker(selection: modeBinding) {
                Text.shell("Choose method").tag(NativeEntryMode.chooseMethod)
                Text.shell("Amount first").tag(NativeEntryMode.amountFirst)
                Text.shell("Full form").tag(NativeEntryMode.fullForm)
            } label: {
                Text.shell("Entry mode")
            }
            .pickerStyle(.menu)
            .disabled(!initialized)
            .accessibilityIdentifier("native.settings.entryMode")
        }

        private var accountPicker: some View {
            Picker(selection: accountBinding) {
                Text.shell("No default account").tag(Optional<ScopedReference<AccountUnit>>.none)
                ForEach(activeUnits, id: \.id) { unit in
                    Text(verbatim: accountLabel(unit))
                        .tag(Optional(ScopedReference<AccountUnit>(spaceID: unit.metadata.spaceID, id: unit.id)))
                }
                if let selected, !activeUnits.contains(where: { $0.id == selected.id }) {
                    Text.shell("Unavailable account").tag(Optional(selected))
                }
            } label: {
                Text.shell("Default account")
            }
            .pickerStyle(.menu)
            .disabled(!initialized || hidden)
            .accessibilityIdentifier("native.settings.defaultAccount")
        }

        @ViewBuilder private var saveControls: some View {
            if accountPage && selectedUnavailable {
                Text.shell("The default account is unavailable. Choose an active account.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Button {
                Task {
                    guard let session else { return }
                    switch page {
                    case .mode: saved = await session.applyMode(mode)
                    case .account(let space):
                        guard let book = ledger.book, book.spaceID == space else { return }
                        saved = await session.selectAccount(selected, in: book)
                    }
                }
            } label: {
                Text.shell("Save")
            }
            .buttonStyle(.actionCapsule)
            .disabled(!initialized || (accountPage && (selectedUnavailable || !matchingSpace)) || session?.busy == true)
            .accessibilityIdentifier("native.settings.saveEntryDefaults")
            if saved {
                Text.shell("Entry defaults saved")
                    .accessibilityIdentifier("native.settings.entryDefaultsSaved")
            }
            if session?.busy == true { ProgressView() }
            if session?.failed == true {
                Text.shell(
                    session?.value == nil
                        ? "Entry defaults could not be opened. Manual entry remains available."
                        : "Entry defaults could not be saved. Your selections remain available."
                )
                .foregroundStyle(.secondary)
                Button {
                    Task { await load() }
                } label: {
                    Text.shell("Retry")
                }
                .buttonStyle(.actionCapsule)
                .disabled(session?.busy == true)
            }
        }

        private var accountPage: Bool {
            if case .account = page { return true }
            return false
        }
        private var matchingSpace: Bool {
            if case .account(let space) = page { return ledger.book?.spaceID == space }
            return true
        }
        private var pageTitle: LocalizedStringKey { accountPage ? "Default account" : "Entry mode" }

        private var activeUnits: [AccountUnit] {
            ledger.book?.units.filter { unit in
                unit.metadata.state.isActive
                    && ledger.book?.accounts.contains(where: {
                        $0.id == unit.account.id && $0.metadata.state.isActive
                    }) == true
            } ?? []
        }

        private var selectedUnavailable: Bool {
            guard let selected else { return false }
            return !activeUnits.contains { $0.id == selected.id && $0.metadata.spaceID == selected.spaceID }
        }

        private var modeBinding: Binding<NativeEntryMode> {
            Binding(
                get: { mode },
                set: {
                    mode = $0; saved = false
                })
        }

        private var accountBinding: Binding<ScopedReference<AccountUnit>?> {
            Binding(
                get: { selected },
                set: {
                    selected = $0; saved = false
                })
        }

        private var revealAccountDetails: some View {
            VStack(alignment: .leading) {
                Button {
                    shell.setAmountsHidden(false)
                } label: {
                    Text.shell("Show amounts")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.settings.showAccountDetails")
                Text.shell("Shows amounts across the app.").font(.footnote).foregroundStyle(Color.primary)
            }
        }

        private func accountLabel(_ unit: AccountUnit) -> String {
            NativeEntryAccountPresentation.label(
                name: ledger.book?.accounts.first { $0.id == unit.account.id }?.name ?? "",
                currency: unit.currency, hidden: hidden, locale: locale)
        }

        private func load() async {
            if session == nil { session = NativeEntrySettingsSession(store: ledger.entryDefaultsStore) }
            guard let session else { return }
            await session.load()
            guard !initialized, let value = session.value else { return }
            mode = value.mode
            if case .account(let space) = page {
                selected = value.defaultUnits.first { $0.spaceID == space }
            }
            initialized = true
        }
    }
#endif
