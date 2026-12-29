#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    extension SetupFlow {
        func fact(_ longevity: NativeLongevitySession?) -> LocalizedStringKey? {
            switch page {
            case .hour: "8 hours of work are one work day."
            case .country:
                longevity.map { life.hasNoTable(in: $0.model) } == true ? "No estimate for this country." : nil
            default: nil
            }
        }
    }

    extension SetupPage {
        var notes: [LocalizedStringKey] {
            switch self {
            case .currency: ["Choose a currency."]
            case .place: ["Choose a type.", "Enter an account name."]
            case .balance: ["Enter the balance."]
            case .hour: ["Enter an amount.", "8 hours of work are one work day."]
            case .country: ["Select a country.", "No estimate for this country."]
            case .birth: ["Enter a birth year that gives an age from 0 to 110."]
            default: []
            }
        }
    }

    struct SetupWords: View {
        let page: SetupPage
        @AccessibilityFocusState.Binding var titled: SetupPage?
        @Environment(SetupFlow.self) private var flow
        @Environment(\.nativeLongevity) private var longevity
        @Environment(\.locale) private var locale
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures

        var body: some View {
            let words = words
            VStack(alignment: .leading, spacing: 8) {
                words.title.font(Font.allo(.title, weight: .bold)).monospacedDigit()
                    .fixedSize(horizontal: false, vertical: true)
                    .contentTransition(reduceMotion ? .identity : .numericText())
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($titled, equals: page)
                    .accessibilityIdentifier("native.setup.title")
                Text.shell(words.reason).font(Font.allo(.body)).foregroundStyle(Lumen.secondaryInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }

        private var words: (title: Text, reason: LocalizedStringKey) {
            switch page {
            case .color:
                (Text.shell("Choose your color"), "Veyrandi uses it in the whole app. You can change it later.")
            case .currency:
                (Text.shell("Which currency do you use?"), "Your first account and your reports use it.")
            case .place:
                (Text.shell("Where is your money?"), "Start with one account. You can add others later.")
            case .balance:
                (Text.shell("How much is there now?"), "An approximate amount is enough. You can correct it later.")
            case .opened:
                (
                    Text.shell("\(NativeNameMask.name(flow.account.saved?.name ?? "", hidden: hidden)) is open"),
                    "This is the first point of your book."
                )
            case .hour:
                (
                    Text.shell("What do you earn in one hour?"),
                    "Costs can show as the work time you gave for them. Enter what you earn in one hour after tax."
                )
            case .price:
                (
                    Text(verbatim: figures.life(hours: flow.price?.hours) ?? Localizer(locale: locale)("Price")),
                    "Drag across the lines. All 40 lines are one work week."
                )
            case .country:
                (
                    Text.shell("Where do you live?"),
                    "A cost can show as a share of the life time that probably remains."
                )
            case .birth: (Text.shell("When were you born?"), "Each stitch is one year. Drag to your age.")
            case .life: life
            case .ready: (Text.shell("Your book is ready"), "Add the first record when you spend or earn.")
            }
        }

        private var life: (Text, LocalizedStringKey) {
            switch flow.estimate(longevity) {
            case .success(let estimate):
                (
                    Text.shell("\(Localizer(locale: locale).yearRange(estimate)) probably remain"), "life.notForecast"
                )
            case .failure(.ageOutsideTable): (Text.shell("No estimate"), "The age is outside the life table.")
            case .failure: (Text.shell("No estimate"), "No approved data covers this country.")
            }
        }
    }

    struct SetupAnswer: View {
        let page: SetupPage
        @FocusState.Binding var typing: SetupPage?
        @Environment(SetupFlow.self) private var flow
        @Environment(\.nativeLongevity) private var longevity
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures

        var body: some View {
            @Bindable var flow = flow
            switch page {
            case .color: SetupColorAnswer()
            case .currency: SetupCurrencyAnswer(account: flow.account)
            case .place: SetupPlaceAnswer(account: flow.account, typing: $typing)
            case .balance: SetupBalanceAnswer(account: flow.account, typing: $typing)
            case .opened: LumenMoneyText(money: flow.account.saved?.opening, size: .hero)
            case .hour:
                SetupFigureField(
                    page: .hour, text: $flow.rate, label: "Hourly rate", currency: flow.account.currency,
                    keyboard: .decimalPad, typing: $typing
                )
                .accessibilityIdentifier("native.setup.rate")
            case .price: price
            case .country: SetupCountryAnswer(life: $flow.life)
            case .birth: birth
            case .life: SetupLifeAnswer(life: $flow.life)
            case .ready:
                if textSize.isAccessibilitySize {
                    ForEach(flow.facts(longevity, locale, hidden: hidden), id: \.self) {
                        Text(verbatim: $0).font(Font.allo(.body, weight: .medium))
                    }
                }
            }
        }

        @ViewBuilder private var price: some View {
            if let price = flow.price {
                let text = Localizer(locale: locale)
                let time = figures.life(hours: price.hours).map { [text.spokenMoney(price.amount), $0] }
                SetupStepper(label: "Price", value: (time ?? [text("Amount hidden")]).joined(separator: ", ")) {
                    flow.price?.move(by: $0)
                } figure: {
                    LumenMoneyText(money: price.amount, size: .hero)
                }
                .accessibilityIdentifier("native.setup.price")
            }
        }

        private var birth: some View {
            let year = flow.birthYear?.formatted(.number.grouping(.never).locale(locale)) ?? "\u{2014}"
            return SetupStepper(label: "Birth year", value: year) {
                flow.setAge((flow.age ?? 30) - $0)
            } figure: {
                Text(verbatim: year).font(Lumen.figureFont(60, weight: .bold, relativeTo: .largeTitle)).fittedFigure()
            }
            .accessibilityIdentifier("native.setup.birth")
        }
    }

    private struct SetupColorAnswer: View {
        @Environment(SetupFlow.self) private var flow
        @Environment(\.nativeAppearanceSession) private var appearance
        @Environment(\.nativePalette) private var current

        var body: some View {
            SetupGrid(columns: 4) {
                ForEach(NativePalette.allCases, id: \.self) { palette in
                    SetupTile(selected: current == palette) {
                        flow.chosen = palette
                        guard let appearance else { return }
                        Task { await appearance.apply(mode: appearance.value.mode, palette: palette) }
                    } label: {
                        Capsule().fill(Lumen.tint(palette)).frame(width: 28, height: 8)
                        Text.shell(LocalizedStringKey(palette.rawValue.capitalized))
                    }
                    .accessibilityIdentifier("native.setup.color.\(palette.rawValue)")
                }
            }
            .allowsHitTesting(appearance?.isSaving != true)
            if appearance?.failed == true {
                Text.shell("The change could not be saved. Try again.").font(Font.allo(.body))
            }
            SetupRestore()
        }
    }

    private struct SetupRestore: View {
        var body: some View {
            NativeDataRestoreLink().font(Font.allo(.body, weight: .medium)).frame(maxWidth: .infinity, minHeight: 44)
        }
    }

    private struct SetupCurrencyAnswer: View {
        @Bindable var account: NativeAccountDraft
        @State private var listing = false
        @AccessibilityFocusState private var focused: Bool
        @Environment(SetupFlow.self) private var flow
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize

        private var name: String { account.code.flatMap(locale.localizedString(forCurrencyCode:)) ?? "" }

        private var chosen: String {
            let code = account.code ?? ""
            return name.isEmpty || textSize.isAccessibilitySize ? code : "\(code) · \(name)"
        }

        var body: some View {
            SetupGrid(columns: 4) {
                ForEach(NativeCurrencySections.common, id: \.self) { code in
                    SetupTile(selected: account.code == code) {
                        account.choose(Currency(supportedCode: code))
                    } label: {
                        Text(verbatim: locale.currencySymbol(code)).font(Font.allo(.title2, weight: .semibold))
                        Text(verbatim: code)
                    }
                    .accessibilityLabel(Text(verbatim: code))
                    .accessibilityValue(Text(verbatim: locale.localizedString(forCurrencyCode: code) ?? ""))
                }
            }
            SetupRow(title: "All currencies", value: chosen) { listing = true }
                .accessibilityValue(Text(verbatim: textSize.isAccessibilitySize ? name : ""))
                .accessibilityFocused($focused)
                .accessibilityIdentifier("native.setup.currency")
                .sheet(
                    isPresented: $listing, onDismiss: { focused = true },
                    content: { SetupCurrencies(selected: account.currency) { account.choose($0) } }
                )
            if flow.route.pages.first == .currency { SetupRestore() }
        }
    }

    private struct SetupPlaceAnswer: View {
        @Bindable var account: NativeAccountDraft
        @FocusState.Binding var typing: SetupPage?
        @Environment(\.locale) private var locale

        var body: some View {
            SetupGrid(columns: 3) {
                ForEach(AccountType.allCases, id: \.self) { type in
                    SetupTile(selected: account.type == type) {
                        account.choose(type, named: name(type), replacing: AccountType.allCases.map(name))
                    } label: {
                        SetupCurveMark(type: type)
                        Text.shell(LocalizedStringKey(type.titleKey))
                    }
                    .accessibilityIdentifier("native.setup.type.\(type.rawValue)")
                }
            }
            TextField(text: $account.name, prompt: Text.shell("Account name").foregroundStyle(Lumen.secondaryInk)) {
                Text.shell("Account name")
            }
            .font(Font.allo(.body)).focused($typing, equals: .place).submitLabel(.done)
            .padding(.horizontal, 16).frame(minHeight: 52).setupCard()
            .accessibilityLabel(Text.shell("Account name"))
            .accessibilityIdentifier("native.setup.account")
        }

        private func name(_ type: AccountType) -> String {
            Localizer(locale: locale)(String.LocalizationValue(type.titleKey))
        }
    }

    private struct SetupBalanceAnswer: View {
        @Bindable var account: NativeAccountDraft
        @FocusState.Binding var typing: SetupPage?
        @State private var importing = false
        @Environment(NativeLedgerSession.self) private var ledger

        var body: some View {
            SetupFigureField(
                page: .balance, text: $account.opening, label: "Balance", currency: account.currency,
                keyboard: .numbersAndPunctuation, typing: $typing
            )
            .accessibilityIdentifier("native.setup.opening")
            DatePicker(selection: $account.date, displayedComponents: .date) { Text.shell("Balance date") }
                .font(Font.allo(.body))
            Button {
                importing = true
            } label: {
                NativeBankImportLabel(spaceID: ledger.spaceID).font(Font.allo(.body, weight: .medium))
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            }
            .accessibilityIdentifier("native.setup.import")
            .sheet(isPresented: $importing) { NativeBankImportSheet() }
        }
    }

    private struct SetupCountryAnswer: View {
        @Binding var life: NativeLongevityDraft
        @State private var listing = false
        @AccessibilityFocusState private var focused: Bool
        @Environment(SetupFlow.self) private var flow
        @Environment(\.nativeLongevity) private var longevity
        @Environment(\.locale) private var locale

        var body: some View {
            SetupRow(
                title: "Country of residence",
                value: life.country.isEmpty ? "" : Localizer(locale: locale).country(life.country)
            ) { listing = true }
            .accessibilityValue(flow.fact(longevity).map { Text.shell($0) } ?? Text(verbatim: ""))
            .accessibilityFocused($focused)
            .accessibilityIdentifier("native.setup.country")
            .sheet(
                isPresented: $listing, onDismiss: { focused = true },
                content: { NavigationStack { NativeCountryList(country: $life.country) } }
            )
            .onChange(of: life.country) { if let longevity { life.follow(longevity.model) } }
        }
    }

    private struct SetupLifeAnswer: View {
        @Binding var life: NativeLongevityDraft
        @Environment(\.nativeLongevity) private var longevity
        @Environment(\.locale) private var locale

        var body: some View {
            let choices = longevity?.model.choices(for: life.country, source: life.source) ?? []
            if choices.count > 1 {
                Picker(selection: $life.choice) {
                    ForEach(choices, id: \.self) {
                        Text(verbatim: Localizer(locale: locale).tableChoice($0)).tag($0)
                    }
                } label: {
                    Text.shell("Life table")
                }
                .pickerStyle(.segmented).accessibilityIdentifier("native.setup.choice")
            }
            Text.shell("life.storage").font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
        }
    }
#endif
