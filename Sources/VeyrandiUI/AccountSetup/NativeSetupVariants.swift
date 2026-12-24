#if DEBUG && os(iOS)
    import Foundation
    import Observation
    public import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    private enum SetupVariant: String, CaseIterable { case a, b, c }
    private enum SetupStep: Int { case currency, account, life, done }
    private enum SetupTrialField: Hashable { case name, opening, life }

    @MainActor @Observable
    private final class SetupTrial {
        var variant = SetupVariant(rawValue: LumenLaunchArgument.string("setup-variant") ?? "") ?? .b
        var step = SetupStep.currency
        var currency = LumenLaunchArgument.string("setup-currency")
        var name = LumenLaunchArgument.string("setup-name") ?? ""
        var opening = LumenLaunchArgument.string("setup-opening") ?? ""
        var type = AccountType.bank
        var date = Date()
        var country = LumenLaunchArgument.string("setup-country") ?? ""
        var birthYear = LumenLaunchArgument.string("setup-year") ?? ""
        var choice = LifeTableChoice.combined
        var invalid: LocalizedStringKey?
        var failsSave = LumenLaunchArgument.string("setup-fail") == "1"
        var failed = false
        var saving = false
        var dark = LumenLaunchArgument.string("setup-dark") == "1"

        init() {
            let requested = LumenLaunchArgument.string("setup-step").flatMap(Int.init).flatMap(SetupStep.init)
            step = requested ?? .currency
        }

        func restart() {
            step = .currency; currency = nil; name = ""; opening = ""; country = ""; birthYear = ""
            invalid = nil; failed = false; type = .bank; choice = .combined
        }

        func opens(_ locale: Locale) -> Bool {
            guard let currency = currency.flatMap(Currency.init(supportedCode:)) else { return false }
            let typed = opening.trimmingCharacters(in: .whitespacesAndNewlines)
            return LocalizedMoneyInput.money(typed.isEmpty ? "0" : typed, currency: currency, locale: locale) != nil
        }

        func blocked(_ locale: Locale) -> LocalizedStringKey? {
            if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return "Enter an account name." }
            return opens(locale) ? nil : "Enter the balance."
        }

        func save() async {
            guard !saving else { return }
            saving = true
            defer { saving = false }
            do { try await Task.sleep(for: .milliseconds(400)) } catch { return }
            failed = failsSave
            failsSave = false
            if !failed { step = .life }
        }

        func saveProfile() {
            let age = Int(birthYear).map { Calendar(identifier: .gregorian).component(.year, from: Date()) - $0 }
            if country.isEmpty {
                invalid = "Select a country."
            } else if age.map({ (0...110).contains($0) }) != true {
                invalid = "Enter a birth year that gives an age from 0 to 110."
            } else {
                invalid = nil; step = .done
            }
        }
    }

    public struct NativeSetupVariants: View {
        @State private var trial = SetupTrial()
        @Environment(\.nativePalette) private var palette

        public init() {}

        public var body: some View {
            Group {
                if trial.step == .done {
                    SetupTrialEnd()
                } else {
                    switch trial.variant {
                    case .a: SetupPages(short: false)
                    case .b: SetupPages(short: true)
                    case .c: SetupGrowingPage()
                    }
                }
            }
            .environment(trial)
            .safeAreaInset(edge: .top, spacing: 0) {
                if LumenLaunchArgument.string("setup-bar") != "0" { bar }
            }
            .tint(ShellTint.color(for: palette))
            .preferredColorScheme(trial.dark ? .dark : nil)
        }

        private var bar: some View {
            HStack(spacing: 12) {
                Picker(selection: $trial.variant) {
                    ForEach(SetupVariant.allCases, id: \.self) { Text(verbatim: $0.rawValue.uppercased()).tag($0) }
                } label: {
                    Text(verbatim: "Variant")
                }
                .pickerStyle(.segmented)
                Menu {
                    Toggle(isOn: $trial.failsSave) { Text(verbatim: "Fail the next save") }
                    Toggle(isOn: $trial.dark) { Text(verbatim: "Dark appearance") }
                    Button { trial.restart() } label: { Text(verbatim: "Start again") }
                } label: {
                    Image(systemName: "ellipsis").frame(width: 44, height: 44)
                }
                .accessibilityLabel(Text(verbatim: "Prototype options"))
            }
            .padding(.horizontal).dynamicTypeSize(...DynamicTypeSize.large).background(Lumen.card)
        }
    }

    private struct SetupTrialEnd: View {
        @Environment(SetupTrial.self) private var trial

        var body: some View {
            ContentUnavailableView {
                Text(verbatim: "Overview opens here")
            } description: {
                Text(verbatim: "Development preview only. Nothing was saved.")
            } actions: {
                Button { trial.restart() } label: { Text(verbatim: "Start again") }.buttonStyle(.actionCapsule)
            }
            .lumenPage()
        }
    }

    private struct SetupDock: View {
        let key: LocalizedStringKey
        let reason: LocalizedStringKey?
        var busy = false
        let action: () -> Void
        @Environment(\.nativePalette) private var palette

        var body: some View {
            VStack(spacing: 8) {
                if let reason {
                    Text.shell(reason).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                        .multilineTextAlignment(.center)
                }
                Button(action: action) {
                    Text.shell(key).font(Font.allo(.body, weight: .medium))
                        .foregroundStyle(ShellTint.ink(for: palette))
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                .lumenPrimaryAction().disabled(reason != nil || busy)
            }
            .padding()
        }
    }

    private struct SetupCurrencyRows: View {
        let codes: [String]
        let select: (String) -> Void
        @Environment(SetupTrial.self) private var trial
        @Environment(\.locale) private var locale

        var body: some View {
            ForEach(codes, id: \.self) { code in
                let name = locale.localizedString(forCurrencyCode: code) ?? code
                Button {
                    select(code)
                } label: {
                    HStack {
                        Text(verbatim: code).foregroundStyle(Color.primary)
                        Text(verbatim: name).foregroundStyle(Lumen.secondaryInk)
                        Spacer()
                        if trial.currency == code { Image(systemName: "checkmark") }
                    }
                    .frame(minHeight: 28)
                }
                .accessibilityLabel(Text(verbatim: code)).accessibilityValue(Text(verbatim: name))
                .accessibilityAddTraits(trial.currency == code ? .isSelected : [])
            }
        }
    }

    private enum SetupCodes {
        static let common = ["EUR", "GEL", "RUB", "USD"]

        static func matching(_ search: String, locale: Locale) -> [String] {
            let term = search.trimmingCharacters(in: .whitespacesAndNewlines)
            return Currency.supportedCodes.filter { code in
                term.isEmpty || code.containsInSearch(term)
                    || locale.localizedString(forCurrencyCode: code)?.containsInSearch(term) == true
            }
        }
    }

    private struct SetupFullCurrencyList: View {
        let showsCommon: Bool
        let select: (String) -> Void
        @State private var search = ""
        @Environment(\.locale) private var locale

        private var idle: Bool { search.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

        var body: some View {
            LumenList {
                if showsCommon, idle { SetupCommonSection(select: select) }
                let codes = SetupCodes.matching(search, locale: locale)
                    .filter { !showsCommon || !idle || !SetupCodes.common.contains($0) }
                if codes.isEmpty {
                    Text.shell("No matching currencies")
                } else {
                    Section {
                        SetupCurrencyRows(codes: codes, select: select)
                    } header: {
                        Text.shell("A to Z")
                    }
                }
            }
            .searchable(
                text: $search, placement: .navigationBarDrawer(displayMode: .always),
                prompt: Text.shell("Currency name or code"))
        }
    }

    private struct SetupCommonSection: View {
        var all: (() -> Void)?
        let select: (String) -> Void
        @Environment(SetupTrial.self) private var trial

        var body: some View {
            Section {
                SetupCurrencyRows(codes: SetupCodes.common, select: select)
                if let all { row(all) }
            } header: {
                Text.shell("Common currencies")
            } footer: {
                Text.shell("Choose the currency for your first account and reports.")
            }
            Section {
                NavigationLink {
                    Text(verbatim: "Development preview only").lumenPage()
                } label: {
                    Text.shell("Restore local backup")
                }
            }
        }

        private func row(_ action: @escaping () -> Void) -> some View {
            Button(action: action) {
                HStack {
                    Text.shell("All currencies").foregroundStyle(Color.primary)
                    Spacer()
                    if let code = trial.currency, !SetupCodes.common.contains(code) {
                        Text(verbatim: code).foregroundStyle(Lumen.secondaryInk)
                        Image(systemName: "checkmark")
                    }
                    Image(systemName: "chevron.forward").font(Font.allo(.footnote))
                        .foregroundStyle(Lumen.secondaryInk).accessibilityHidden(true)
                }
                .frame(minHeight: 28)
            }
        }
    }

    private struct SetupAccountSections: View {
        @FocusState.Binding var focus: SetupTrialField?
        @Environment(SetupTrial.self) private var trial

        var body: some View {
            @Bindable var trial = trial
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text.shell("Account name").font(Font.allo(.subheadline)).accessibilityHidden(true)
                    TextField(text: $trial.name, prompt: Text(verbatim: "")) { Text.shell("Account name") }
                        .focused($focus, equals: .name)
                        .accessibilityLabel(Text.shell("Account name")).accessibilityIdentifier("setup.trial.name")
                }
                .lumenRowID(SetupTrialField.name)
                VStack(alignment: .leading, spacing: 8) {
                    balance.font(Font.allo(.subheadline)).accessibilityHidden(true)
                    TextField(text: $trial.opening, prompt: Text(verbatim: "0")) { balance }
                        .keyboardType(.numbersAndPunctuation).focused($focus, equals: .opening)
                        .accessibilityLabel(balance).accessibilityIdentifier("setup.trial.opening")
                }
                .lumenRowID(SetupTrialField.opening)
                DatePicker(selection: $trial.date, displayedComponents: .date) { Text.shell("Balance date") }
                Picker(selection: $trial.type) {
                    ForEach(AccountType.allCases, id: \.self) {
                        Text.shell(LocalizedStringKey($0.rawValue.capitalized)).tag($0)
                    }
                } label: {
                    Text.shell("Account type")
                }
            }
            .disabled(trial.saving)
            if trial.failed {
                Section { Text.shell("Setup was not saved. Your entries remain available.") }
            }
            Section {
                Button {
                } label: {
                    Label {
                        Text.shell("Import a bank file")
                    } icon: {
                        Image(systemName: "doc.badge.plus")
                    }
                }
            }
        }

        private var balance: Text { Text.shell("Balance · \(trial.currency ?? "")") }
    }

    private struct SetupLifeSections: View {
        @Binding var selecting: Bool
        @Environment(SetupTrial.self) private var trial
        @Environment(\.locale) private var locale

        var body: some View {
            @Bindable var trial = trial
            Section {
                Text.shell("life.offer").lumenRowID(SetupTrialField.life)
            }
            Section {
                NativeCountryCard(country: trial.country, birthYear: $trial.birthYear, selecting: $selecting)
                if !trial.country.isEmpty {
                    Picker(selection: $trial.choice) {
                        ForEach(LifeTableChoice.allCases, id: \.self) {
                            Text(verbatim: Localizer(locale: locale).tableChoice($0)).tag($0)
                        }
                    } label: {
                        Text.shell("Life table")
                    }
                }
                if let invalid = trial.invalid { Text.shell(invalid).foregroundStyle(Lumen.secondaryInk) }
            } footer: {
                Text.shell("life.storage")
            }
            .onChange(of: [trial.country, trial.birthYear]) { trial.invalid = nil }
        }
    }

    private struct SetupSkip: ToolbarContent {
        let trial: SetupTrial

        var body: some ToolbarContent {
            ToolbarItem(placement: .topBarTrailing) {
                Button { trial.step = .done } label: { Text.shell("Skip") }
            }
        }
    }

    private struct SetupPages: View {
        let short: Bool
        @State private var listing = false
        @State private var selecting = false
        @FocusState private var focus: SetupTrialField?
        @Environment(SetupTrial.self) private var trial
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize

        private var path: Binding<[SetupStep]> {
            Binding(
                get: {
                    switch trial.step {
                    case .currency: []
                    case .account: [.account]
                    case .life, .done: [.account, .life]
                    }
                },
                set: { if trial.step != .life { trial.step = $0.last ?? .currency } })
        }

        var body: some View {
            NavigationStack(path: path) {
                currency
                    .navigationTitle(Text.shell("Currency")).navigationSubtitle(count(1))
                    .safeAreaBar(edge: .bottom) {
                        SetupDock(key: "Continue", reason: trial.currency == nil ? "Choose a currency." : nil) {
                            trial.step = .account
                        }
                    }
                    .navigationDestination(isPresented: $listing) {
                        SetupFullCurrencyList(showsCommon: false) { trial.currency = $0; listing = false }
                            .navigationTitle(Text.shell("All currencies")).toolbarTitleDisplayMode(.inline)
                    }
                    .navigationDestination(for: SetupStep.self) { step in
                        if step == .life { life } else { account }
                    }
            }
        }

        private func count(_ step: Int) -> Text { Text.shell("\(step) of \(3)") }

        @ViewBuilder private var currency: some View {
            if short {
                LumenList { SetupCommonSection(all: { listing = true }) { trial.currency = $0 } }
            } else {
                SetupFullCurrencyList(showsCommon: true) { trial.currency = $0 }
            }
        }

        private var account: some View {
            LumenForm { SetupAccountSections(focus: $focus) }
                .lumenRevealsFocus(focus)
                .navigationTitle(Text.shell("First account")).navigationSubtitle(count(2))
                .toolbarTitleDisplayMode(focus == nil ? .automatic : .inline)
                .safeAreaBar(edge: .bottom) {
                    SetupDock(key: "Create account", reason: trial.blocked(locale), busy: trial.saving) {
                        focus = nil
                        Task { await trial.save() }
                    }
                }
        }

        private var life: some View {
            LumenForm { SetupLifeSections(selecting: $selecting) }
                .navigationTitle(Text.shell("Life-time estimate")).navigationSubtitle(count(3))
                .toolbarTitleDisplayMode(textSize.isAccessibilitySize ? .inline : .automatic)
                .navigationBarBackButtonHidden()
                .toolbar { SetupSkip(trial: trial) }
                .safeAreaBar(edge: .bottom) { SetupDock(key: "Save", reason: nil) { trial.saveProfile() } }
                .navigationDestination(isPresented: $selecting) {
                    @Bindable var trial = trial
                    NativeCountryList(country: $trial.country)
                }
        }
    }

    private struct SetupGrowingPage: View {
        @State private var listing = false
        @State private var selecting = false
        @FocusState private var focus: SetupTrialField?
        @Environment(SetupTrial.self) private var trial
        @Environment(\.locale) private var locale
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            NavigationStack {
                ScrollViewReader { proxy in
                    LumenForm {
                        if trial.step == .currency {
                            SetupCommonSection(all: { listing = true }) { choose($0) }
                        } else {
                            Section {
                                answer("Currency", trial.currency ?? "") {
                                    withAnimation(motion) { trial.step = .currency }
                                }
                                if trial.step == .life { answer("First account", trial.name, change: nil) }
                            }
                        }
                        if trial.step == .account { SetupAccountSections(focus: $focus) }
                        if trial.step == .life { SetupLifeSections(selecting: $selecting) }
                    }
                    .lumenRevealsFocus(focus)
                    .onChange(of: trial.step) {
                        if trial.step == .life { proxy.scrollTo(SetupTrialField.life, anchor: .top) }
                    }
                }
                .navigationTitle(Text.shell(title))
                .navigationSubtitle(Text.shell("\(trial.step.rawValue + 1) of \(3)"))
                .toolbarTitleDisplayMode(
                    focus == nil && !(trial.step == .life && textSize.isAccessibilitySize) ? .automatic : .inline)
                .toolbar { if trial.step == .life { SetupSkip(trial: trial) } }
                .safeAreaBar(edge: .bottom) { dock }
                .navigationDestination(isPresented: $listing) {
                    SetupFullCurrencyList(showsCommon: false) { choose($0); listing = false }
                        .navigationTitle(Text.shell("All currencies")).toolbarTitleDisplayMode(.inline)
                }
                .navigationDestination(isPresented: $selecting) {
                    @Bindable var trial = trial
                    NativeCountryList(country: $trial.country)
                }
            }
        }

        private var title: LocalizedStringKey {
            switch trial.step {
            case .currency: "Currency"
            case .account: "First account"
            case .life, .done: "Life-time estimate"
            }
        }

        private var motion: Animation? { reduceMotion ? nil : Motion.settle() }

        private func choose(_ code: String) {
            withAnimation(motion) { trial.currency = code; trial.step = .account }
        }

        @ViewBuilder private var dock: some View {
            switch trial.step {
            case .currency: SetupDock(key: "Create account", reason: "Choose a currency.") {}
            case .account:
                SetupDock(key: "Create account", reason: trial.blocked(locale), busy: trial.saving) {
                    focus = nil
                    Task { await trial.save() }
                }
            case .life, .done: SetupDock(key: "Save", reason: nil) { trial.saveProfile() }
            }
        }

        private func answer(_ key: LocalizedStringKey, _ value: String, change: (() -> Void)?) -> some View {
            Button { change?() } label: {
                LabeledContent {
                    Text(verbatim: value)
                } label: {
                    Text.shell(key).foregroundStyle(Color.primary)
                }
            }
            .disabled(change == nil || trial.step == .life)
        }
    }
#endif
