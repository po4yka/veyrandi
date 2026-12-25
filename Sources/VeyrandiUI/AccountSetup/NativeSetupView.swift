#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeSetupView: View {
        private enum SetupField: Hashable { case account, opening }
        let onAccepted: () -> Void
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.dismiss) private var dismiss
        @Environment(\.nativePalette) private var palette
        @State private var draft: NativeAccountDraft
        @State private var search = ""
        @State private var accountStep = false
        @FocusState private var focus: SetupField?

        init(now: Date, onAccepted: @escaping () -> Void) {
            self.onAccepted = onAccepted
            _draft = State(initialValue: NativeAccountDraft(now: now, type: .bank))
        }

        private var locked: Bool { ledger.isSaving || ledger.failure == .unknownOutcome }

        var body: some View {
            NavigationStack {
                Group {
                    if accountStep {
                        accountForm
                    } else {
                        currencies
                    }
                }
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(role: .close) { dismiss() }.disabled(locked)
                            .accessibilityIdentifier("native.accounts.cancel")
                    }
                }
            }
            .interactiveDismissDisabled(locked)
        }

        private var currencies: some View {
            LumenList {
                NativeCurrencySections(selected: draft.currency, search: search) { draft.choose($0) }
            }
            .searchable(text: $search, prompt: Text.shell("Currency name or code"))
            .onChange(of: search) {
                if let code = draft.code, !NativeCurrencySections.matches(code, search, locale) {
                    draft.choose(nil)
                }
            }
            .accessibilityIdentifier("native.setup.currency")
            .navigationTitle(Text.shell("Currency"))
            .safeAreaBar(edge: .bottom) {
                primary(
                    "Continue", identifier: "native.setup.continue",
                    reason: draft.currency == nil ? "Choose a currency." : nil
                ) { accountStep = true }
            }
        }

        private var accountForm: some View {
            LumenForm {
                Section { fields }.disabled(locked)
                if ledger.failure != nil { Section { NativeSetupFailure() } }
            }
            .lumenRevealsFocus(focus)
            .navigationTitle(Text.shell("New account"))
            .toolbarTitleDisplayMode(focus == nil ? .automatic : .inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        accountStep = false
                    } label: {
                        Text.shell("Back")
                    }
                    .disabled(locked)
                }
            }
            .onDisappear { Task { await draft.release(in: ledger) } }
            .safeAreaBar(edge: .bottom) {
                primary(
                    "Create account", identifier: "native.setup.save", enabled: !locked && !draft.isSaving,
                    reason: draft.blocked(locale)
                ) {
                    Task { if await draft.save(in: ledger, locale: locale) { onAccepted() } }
                }
            }
        }

        @ViewBuilder private var fields: some View {
            VStack(alignment: .leading, spacing: 8) {
                Text.shell("Account name").font(Font.allo(.subheadline)).accessibilityHidden(true)
                TextField(text: $draft.name, prompt: Text(verbatim: "")) { Text.shell("Account name") }
                    .focused($focus, equals: .account)
                    .accessibilityLabel(Text.shell("Account name"))
                    .accessibilityIdentifier("native.setup.account")
            }
            .lumenRowID(SetupField.account)
            LumenPicker(selection: $draft.type) {
                ForEach(AccountType.allCases, id: \.self) { type in
                    Text.shell(LocalizedStringKey(type.rawValue.capitalized)).tag(Optional(type))
                }
            } label: {
                Text.shell("Account type")
            }
            DatePicker(selection: $draft.date, displayedComponents: .date) { Text.shell("Balance date") }
            VStack(alignment: .leading, spacing: 8) {
                balanceLabel.font(Font.allo(.subheadline)).accessibilityHidden(true)
                TextField(text: $draft.opening, prompt: Text(verbatim: "0").foregroundStyle(Lumen.secondaryInk)) {
                    balanceLabel
                }
                .fieldKeyboard(.numbersAndPunctuation)
                .focused($focus, equals: .opening)
                .accessibilityLabel(balanceLabel)
                .accessibilityIdentifier("native.setup.opening")
            }
            .lumenRowID(SetupField.opening)
        }

        private var balanceLabel: Text { Text.shell("Balance · \(draft.code ?? "")") }

        private func primary(
            _ key: LocalizedStringKey, identifier: String, enabled: Bool = true, reason: LocalizedStringKey?,
            action: @escaping () -> Void
        ) -> some View {
            VStack(spacing: 8) {
                if enabled, let reason {
                    Text.shell(reason).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                        .accessibilityIdentifier("\(identifier).reason")
                }
                Button(action: action) {
                    Text.shell(key).font(Font.allo(.body, weight: .medium))
                        .foregroundStyle(ShellTint.ink(for: palette))
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                .lumenPrimaryAction().disabled(!enabled || reason != nil)
                .accessibilityIdentifier(identifier)
            }
            .padding()
        }
    }

    struct NativeCurrencySections: View {
        static let common = ["EUR", "GEL", "RUB", "USD"]
        let selected: Currency?
        let search: String
        let select: (Currency) -> Void
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize

        static func matches(_ code: String, _ search: String, _ locale: Locale) -> Bool {
            let term = search.trimmingCharacters(in: .whitespacesAndNewlines)
            return term.isEmpty || code.containsInSearch(term)
                || locale.localizedString(forCurrencyCode: code)?.containsInSearch(term) == true
        }

        var body: some View {
            let searching = !search.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            let codes = Currency.supportedCodes.filter {
                Self.matches($0, search, locale) && (searching || !Self.common.contains($0))
            }
            let current = Set(Locale.commonISOCurrencyCodes)
            if !searching { section("Common currencies", Self.common) }
            section("A to Z", codes.filter(current.contains))
            section("Other currencies", codes.filter { !current.contains($0) })
            if codes.isEmpty { Text.shell("No matching currencies") }
        }

        @ViewBuilder private func section(_ title: LocalizedStringKey, _ codes: [String]) -> some View {
            if !codes.isEmpty {
                Section {
                    ForEach(codes, id: \.self, content: row)
                } header: {
                    Text.shell(title)
                }
            }
        }

        private func row(_ code: String) -> some View {
            let layout =
                textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
            return Button {
                if let currency = Currency(supportedCode: code) { select(currency) }
            } label: {
                HStack {
                    layout {
                        Text(verbatim: code)
                        LumenWords(verbatim: locale.localizedString(forCurrencyCode: code) ?? code)
                            .foregroundStyle(Lumen.secondaryInk)
                    }
                    Spacer()
                    if selected?.code == code { Image(systemName: "checkmark") }
                }
            }
            .accessibilityLabel(Text(verbatim: code))
            .accessibilityValue(Text(verbatim: locale.localizedString(forCurrencyCode: code) ?? ""))
            .accessibilityAddTraits(selected?.code == code ? .isSelected : [])
        }
    }
#endif
