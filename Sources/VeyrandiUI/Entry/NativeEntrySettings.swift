#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Entry preferences change only after an explicit, durable Save.
    struct NativeEntrySettings: View {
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
                modePicker
                accountPicker
                if hidden { revealAccountDetails }
                saveControls
            } header: {
                Text.shell("Entry defaults")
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
            if selectedUnavailable {
                Text.shell("The default account is unavailable. Choose an active account.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Button {
                Task {
                    guard let session, let book = ledger.book else { return }
                    saved = await session.apply(mode: mode, unit: selected, in: book)
                }
            } label: {
                Text.shell("Save")
            }
            .buttonStyle(.actionCapsule)
            .disabled(!initialized || selectedUnavailable || session?.busy == true || ledger.book == nil)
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
                    Text.shell("Show account details")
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
            guard !initialized, let value = session.value, let book = ledger.book else { return }
            mode = value.mode
            selected = value.defaultUnits.first { $0.spaceID == book.spaceID }
            initialized = true
        }
    }
#endif
