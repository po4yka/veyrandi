#if DEBUG && os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    extension SetupJourney {
        func symbol(_ code: String, _ locale: Locale) -> String {
            let style = Decimal.FormatStyle.Currency(code: code, locale: locale).presentation(.narrow)
                .precision(.fractionLength(0))
            return Decimal.zero.formatted(style).filter { !$0.isNumber && !$0.isWhitespace }
        }

        func shown(_ value: Double, _ locale: Locale) -> String {
            let digits = value == value.rounded() ? 0 : 2
            return value.formatted(
                .currency(code: code ?? "EUR").locale(locale).presentation(.narrow).precision(.fractionLength(digits)))
        }

        func span(_ hours: Double, _ locale: Locale) -> String {
            Duration.seconds((hours * 60).rounded() * 60).formatted(
                .units(allowed: [.hours, .minutes], width: .abbreviated).locale(locale))
        }
    }

    struct JourneyStage: View {
        @Environment(SetupJourney.self) private var journey
        @Environment(\.locale) private var locale
        @Environment(\.layoutDirection) private var direction
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            GeometryReader { geometry in
                let pose = journey.pose(locale)
                ZStack {
                    WeaveStage(pose: pose, follows: journey.follows)
                    overlay(geometry.size, Weave(pose: pose, size: geometry.size))
                }
                .contentShape(.rect)
                .highPriorityGesture(drag(geometry.size), isEnabled: [.price, .birth].contains(journey.page))
            }
            .nativeScrubHaptic(journey.page == .price ? Int(journey.hours(locale)) : journey.birthYear)
        }

        @ViewBuilder private func overlay(_ size: CGSize, _ weave: Weave) -> some View {
            switch journey.page {
            case .currency:
                if let code = journey.code {
                    Text(verbatim: journey.symbol(code, locale))
                        .font(Lumen.figureFont(76, weight: .bold, relativeTo: .largeTitle))
                        .lineLimit(1).minimumScaleFactor(0.2)
                        .frame(width: min(size.width, size.height) * 0.44, height: min(size.width, size.height) * 0.4)
                        .dynamicTypeSize(.large)
                        .id(code).transition(.opacity).animation(Motion.fade, value: code)
                        .accessibilityHidden(true)
                }
            case .opened: JourneyKnotRing()
            case .country: JourneyScene(country: journey.country, size: size)
            case .birth, .life: JourneyStitches().transition(.opacity)
            case .ready: if !textSize.isAccessibilitySize { beads(size, weave) }
            default: EmptyView()
            }
        }

        private func beads(_ size: CGSize, _ weave: Weave) -> some View {
            let facts = journey.facts(locale)
            return ForEach(facts.indices, id: \.self) { index in
                JourneyBead(text: facts[index], delay: 0.45 + 0.12 * Double(index))
                    .frame(maxWidth: size.width * 0.42)
                    .position(
                        Weave.point(
                            weave.thread([5, 25, 15, 35][index]).points, at: [0.23, 0.42, 0.68, 0.76][index]))
            }
        }

        private func drag(_ size: CGSize) -> some Gesture {
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    journey.follows = true
                    if journey.page == .price {
                        let part = (size.height * 0.97 - value.location.y) / (size.height * 0.94)
                        journey.setPrice(
                            min(max(part, 0), 1) * SetupJourney.week * journey.hourly(locale), locale)
                    } else {
                        let inset = max(20, (size.width - 520) / 2)
                        let place = min(max((value.location.x - inset) / (size.width - 2 * inset), 0), 0.999)
                        let column = Int((direction == .rightToLeft ? 1 - place : place) * 10)
                        let row = min(max(Int(value.location.y / size.height * 10), 0), 9)
                        journey.birthYear = journey.thisYear - min(row * 10 + column + 1, 99)
                    }
                }
                .onEnded { _ in journey.follows = false }
        }
    }

    private struct JourneyKnotRing: View {
        @State private var drawn = false
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            Circle().trim(from: 0, to: drawn ? 1 : 0)
                .stroke(.tint, style: StrokeStyle(lineWidth: LumenThreadPaint.line + 0.2, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .background { Circle().fill(Lumen.page).opacity(drawn ? 1 : 0) }
                .overlay { Circle().fill(.tint).padding(14).scaleEffect(drawn ? 1 : 0.5).opacity(drawn ? 1 : 0) }
                .frame(width: 44, height: 44)
                .onAppear {
                    withAnimation(
                        reduceMotion
                            ? Motion.settle(Motion.reduced) : Motion.settle(Motion.long).delay(Motion.seconds(.milliseconds(700)))
                    ) { drawn = true }
                }
                .accessibilityHidden(true)
        }
    }

    private struct JourneyStitches: View {
        var body: some View {
            Canvas { context, size in
                let inset = max(20, (size.width - 520) / 2)
                let step = (size.width - 2 * inset) / 10
                for column in 1..<10 {
                    context.fill(
                        Path(CGRect(x: inset + step * Double(column) - 2.5, y: 0, width: 5, height: size.height)),
                        with: .color(Lumen.page))
                }
            }
            .allowsHitTesting(false).accessibilityHidden(true)
        }
    }

    private struct JourneyBead: View {
        let text: String
        let delay: Double
        @State private var shown = false

        var body: some View {
            HStack(spacing: 8) {
                Circle().fill(.tint).frame(width: 8, height: 8)
                Text(verbatim: text).font(Font.allo(.subheadline, weight: .medium)).lineLimit(1)
            }
            .padding(.horizontal, 12).padding(.vertical, 8).background(Lumen.card, in: .capsule)
            .opacity(shown ? 1 : 0)
            .onAppear { withAnimation(Motion.fade.delay(delay)) { shown = true } }
        }
    }

    private struct JourneyScene: View {
        let country: String
        let size: CGSize
        @State private var staged: String?
        @State private var raised = false
        @State private var travel = 0.0
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.colorScheme) private var scheme
        @Environment(\.nativePalette) private var palette

        private var frame: CGSize {
            let scene = NativeCountryScene.size
            let scale = min((size.width - 40) / scene.width, size.height * 0.76 / scene.height)
            return CGSize(width: scene.width * scale, height: scene.height * scale)
        }

        var body: some View {
            ZStack(alignment: .bottom) {
                Color.clear
                if let staged {
                    NativeCountrySceneView(
                        scene: .of(staged), ink: NativeCountryInk(palette: palette, dark: scheme == .dark),
                        raised: raised, travel: travel, still: reduceMotion
                    )
                    .id(staged).frame(width: frame.width, height: frame.height)
                }
            }
            .padding(.bottom, size.height * 0.2)
            .task(id: country) {
                guard !country.isEmpty else { return }
                raised = false
                do {
                    try await Task.sleep(for: staged == nil ? Motion.long : Motion.medium)
                    staged = country; travel = 0
                    try await Task.sleep(for: Motion.stagger)
                    raised = true
                    withAnimation(Motion.settle(Motion.lumenDuration * 2.4)) { travel = 1 }
                } catch {}
            }
        }
    }

    struct JourneyWords: View {
        @Environment(SetupJourney.self) private var journey
        @Environment(\.locale) private var locale
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            let words = words
            VStack(alignment: .leading, spacing: 8) {
                Text(verbatim: words.title).font(Font.allo(.title, weight: .bold)).monospacedDigit()
                    .fixedSize(horizontal: false, vertical: true)
                    .contentTransition(reduceMotion ? .identity : .numericText())
                    .accessibilityAddTraits(.isHeader)
                Text(verbatim: words.reason).font(Font.allo(.body)).foregroundStyle(Lumen.secondaryInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }

        private var words: (title: String, reason: String) {
            switch journey.page {
            case .color: ("Choose your color", "Veyrandi uses it in the whole app. You can change it later.")
            case .currency: ("Which currency do you use?", "Your first account and your reports use it.")
            case .place: ("Where is your money?", "Start with one account. You can add others later.")
            case .balance: ("How much is there now?", "An approximate amount is enough. You can correct it later.")
            case .opened: ("\(journey.name) is open", "This is the first point of your book.")
            case .hour: ("What do you earn in one hour?", "Then a price can show as work time. One line is one hour.")
            case .price:
                (
                    "\(journey.span(journey.hours(locale), locale)) of work",
                    "Drag across the lines. All 40 lines are one work week."
                )
            case .country: ("Where do you live?", "A cost can show as a share of the life time that probably remains.")
            case .birth: ("When were you born?", "Each stitch is one year. Drag to your age.")
            case .life: life
            case .ready: ("Your book is ready", "Add the first record when you spend or earn.")
            }
        }

        private var life: (String, String) {
            let text = Localizer(locale: locale)
            guard let estimate = journey.estimate() else {
                return ("No estimate", "There is no life table for this country and age.")
            }
            return (
                "\(text.yearRange(estimate)) probably remain",
                "This is the average of a group of people, not a personal forecast."
            )
        }
    }

    struct JourneyAnswer: View {
        @FocusState.Binding var typing: JourneyPage?
        @State private var listing = false
        @Environment(SetupJourney.self) private var journey
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            @Bindable var journey = journey
            switch journey.page {
            case .color:
                grid(4) {
                    ForEach(NativePalette.allCases, id: \.self) { palette in
                        JourneyTile(selected: journey.palette == palette) {
                            journey.chosen = palette
                        } label: {
                            Capsule().fill(ShellTint.color(for: palette)).frame(width: 28, height: 8)
                            Text.shell(LocalizedStringKey(palette.rawValue.capitalized))
                        }
                    }
                }
                extra("Restore local backup")
            case .currency:
                grid(4) {
                    ForEach(["EUR", "GEL", "RUB", "USD"], id: \.self) { code in
                        JourneyTile(selected: journey.code == code) {
                            journey.code = code
                        } label: {
                            Text(verbatim: journey.symbol(code, locale)).font(Font.allo(.title2, weight: .semibold))
                            Text(verbatim: code)
                        }
                        .accessibilityLabel(Text(verbatim: locale.localizedString(forCurrencyCode: code) ?? code))
                    }
                }
                Button { listing = true } label: { row(Text.shell("All currencies"), value: journey.code ?? "") }
                    .buttonStyle(.plain)
                    .sheet(isPresented: $listing) { JourneyCurrencies() }
            case .place:
                grid(3) {
                    ForEach(AccountType.allCases, id: \.self) { type in
                        JourneyTile(selected: journey.type == type) {
                            select(type)
                        } label: {
                            JourneyCurveMark(type: type)
                            Text.shell(LocalizedStringKey(type.rawValue.capitalized))
                        }
                    }
                }
                TextField(text: $journey.name, prompt: Text.shell("Account name").foregroundStyle(Lumen.secondaryInk)) { Text.shell("Account name") }
                    .font(Font.allo(.body)).focused($typing, equals: .place).submitLabel(.done)
                    .padding(.horizontal, 16).frame(minHeight: 52)
                    .background(Lumen.card, in: .rect(cornerRadius: Lumen.innerRadius + 4, style: .continuous))
                    .accessibilityIdentifier("setup.journey.name")
            case .balance:
                JourneyFigureField(page: .balance, text: $journey.opening, label: "Balance", typing: $typing)
                    .accessibilityIdentifier("setup.journey.opening")
                if journey.failed {
                    Text.shell("Setup was not saved. Your entries remain available.").font(Font.allo(.body))
                }
                DatePicker(selection: $journey.date, displayedComponents: .date) { Text.shell("Balance date") }
                    .font(Font.allo(.body))
                if typing == nil { extra("Import a bank file") }
            case .opened:
                LumenMoneyText(money: journey.money(journey.opening, locale), size: .hero)
            case .hour:
                JourneyFigureField(page: .hour, text: $journey.rate, label: "Hourly rate", typing: $typing)
                    .accessibilityIdentifier("setup.journey.rate")
            case .price:
                JourneyStepper(
                    figure: journey.shown(journey.price ?? 0, locale),
                    spoken: "\(journey.shown(journey.price ?? 0, locale)), \(journey.span(journey.hours(locale), locale))"
                ) { journey.setPrice((journey.price ?? 0) + Double($0) * journey.step(locale), locale) }
            case .country:
                Button {
                    listing = true
                } label: {
                    row(
                        Text.shell("Country of residence"),
                        value: journey.country.isEmpty
                            ? "" : Localizer(locale: locale).country(journey.country))
                }
                .buttonStyle(.plain).accessibilityIdentifier("setup.journey.country")
                .sheet(isPresented: $listing) {
                    NavigationStack { NativeCountryList(country: $journey.country) }
                }
            case .birth:
                JourneyStepper(
                    figure: journey.birthYear.map(String.init) ?? "—", spoken: journey.birthYear.map(String.init) ?? "—"
                ) { change in
                    let year = (journey.birthYear ?? journey.thisYear - 30) + change
                    journey.birthYear = min(max(year, journey.thisYear - 99), journey.thisYear)
                }
            case .life:
                Picker(selection: $journey.choice) {
                    ForEach(LifeTableChoice.allCases, id: \.self) {
                        Text(verbatim: Localizer(locale: locale).tableChoice($0)).tag($0)
                    }
                } label: {
                    Text.shell("Life table")
                }
                .pickerStyle(.segmented)
                Text.shell("life.storage").font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
            case .ready:
                if textSize.isAccessibilitySize {
                    ForEach(journey.facts(locale), id: \.self) { Text(verbatim: $0).font(Font.allo(.body, weight: .medium)) }
                }
            }
        }

        private func grid(_ count: Int, @ViewBuilder _ tiles: () -> some View) -> some View {
            let columns = textSize.isAccessibilitySize ? 1 : count
            return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: columns), spacing: 8) {
                tiles()
            }
        }

        private func select(_ type: AccountType) {
            let known = AccountType.allCases.map { locale.accountName($0) }
            if journey.name.isEmpty || known.contains(journey.name) { journey.name = locale.accountName(type) }
            journey.type = type
        }

        private func extra(_ key: LocalizedStringKey) -> some View {
            Button {} label: {
                Text.shell(key).font(Font.allo(.body, weight: .medium)).frame(maxWidth: .infinity, minHeight: 44)
            }
        }

        private func row(_ title: Text, value: String) -> some View {
            let layout =
                textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
            return HStack {
                layout {
                    title
                    Spacer(minLength: 0)
                    Text(verbatim: value).foregroundStyle(Lumen.secondaryInk)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.forward").font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                    .accessibilityHidden(true)
            }
            .font(Font.allo(.body)).padding(.horizontal, 16).frame(minHeight: 52)
            .background(Lumen.card, in: .rect(cornerRadius: Lumen.innerRadius + 4, style: .continuous))
            .contentShape(.rect)
        }
    }

    extension Locale {
        fileprivate func accountName(_ type: AccountType) -> String {
            Localizer(locale: self)(String.LocalizationValue(type.rawValue.capitalized))
        }
    }

    private struct JourneyTile<Label: View>: View {
        let selected: Bool
        let action: () -> Void
        @ViewBuilder let label: Label

        var body: some View {
            Button(action: action) {
                VStack(spacing: 8) { label }
                    .font(Font.allo(.subheadline, weight: selected ? .semibold : .regular)).lineLimit(1)
                    .minimumScaleFactor(0.7).padding(.horizontal, 4)
                    .frame(maxWidth: .infinity, minHeight: 72)
                    .background(Lumen.card, in: .rect(cornerRadius: Lumen.innerRadius + 4, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: Lumen.innerRadius + 4, style: .continuous)
                            .strokeBorder(.tint, lineWidth: 2).opacity(selected ? 1 : 0)
                    }
                    .contentShape(.rect)
            }
            .buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
        }
    }

    private struct JourneyCurveMark: View {
        let type: AccountType

        var body: some View {
            Canvas { context, size in
                guard let curve = WeaveCurve(rawValue: type.rawValue) else { return }
                let thread = Weave(pose: .account(curve), size: size).thread(0)
                context.stroke(
                    Path(Weave.path(thread.points)), with: .style(.tint),
                    style: StrokeStyle(lineWidth: LumenThreadPaint.line, lineCap: .round))
            }
            .frame(width: 52, height: 26).accessibilityHidden(true)
        }
    }

    private struct JourneyFigureField: View {
        let page: JourneyPage
        @Binding var text: String
        let label: LocalizedStringKey
        @FocusState.Binding var typing: JourneyPage?
        @Environment(SetupJourney.self) private var journey
        @Environment(\.locale) private var locale

        var body: some View {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                TextField(text: $text, prompt: Text(verbatim: "0").foregroundStyle(Lumen.secondaryInk)) { Text.shell(label) }
                    .keyboardType(.decimalPad).focused($typing, equals: page).fixedSize()
                Text(verbatim: journey.symbol(journey.code ?? "EUR", locale)).foregroundStyle(Lumen.secondaryInk)
                    .accessibilityHidden(true)
                Spacer(minLength: 0)
            }
            .font(Lumen.figureFont(text.count > 7 ? 40 : 60, weight: .bold, relativeTo: .largeTitle))
            .contentShape(.rect).onTapGesture { typing = page }
            .task { if LumenLaunchArgument.string("setup-keyboard") != "0" { typing = page } }
        }
    }

    private struct JourneyStepper: View {
        let figure: String
        let spoken: String
        let change: (Int) -> Void
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            HStack(spacing: 12) {
                step("minus", -1)
                Text(verbatim: figure).font(Lumen.figureFont(60, weight: .bold, relativeTo: .largeTitle))
                    .fittedFigure().contentTransition(reduceMotion ? .identity : .numericText())
                    .frame(maxWidth: .infinity)
                step("plus", 1)
            }
            .accessibilityElement(children: .ignore).accessibilityLabel(Text(verbatim: spoken))
            .accessibilityAdjustableAction { change($0 == .increment ? 1 : -1) }
        }

        private func step(_ symbol: String, _ amount: Int) -> some View {
            Button { change(amount) } label: { Image(systemName: symbol).frame(width: 28, height: 28) }
                .buttonStyle(.glass).buttonBorderShape(.circle).buttonRepeatBehavior(.enabled)
        }
    }

    private struct JourneyCurrencies: View {
        @State private var search = ""
        @Environment(SetupJourney.self) private var journey
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) private var locale

        var body: some View {
            let term = search.trimmingCharacters(in: .whitespacesAndNewlines)
            NavigationStack {
                LumenList {
                    ForEach(
                        Currency.supportedCodes.filter { code in
                            term.isEmpty || code.containsInSearch(term)
                                || locale.localizedString(forCurrencyCode: code)?.containsInSearch(term) == true
                        }, id: \.self
                    ) { code in
                        Button {
                            journey.code = code
                            dismiss()
                        } label: {
                            HStack {
                                Text(verbatim: code).foregroundStyle(Color.primary)
                                Text(verbatim: locale.localizedString(forCurrencyCode: code) ?? code)
                                    .foregroundStyle(Lumen.secondaryInk)
                            }
                        }
                    }
                }
                .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always))
                .navigationTitle(Text.shell("All currencies")).toolbarTitleDisplayMode(.inline)
            }
        }
    }
#endif
