#if DEBUG && os(iOS)
    import Foundation
    import Observation
    public import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    enum JourneyPage: Int, CaseIterable { case color, currency, place, balance, opened, hour, price, country, birth, life, ready }

    @MainActor @Observable
    final class SetupJourney {
        static let week = 40.0

        var page = LumenLaunchArgument.string("setup-page").flatMap(Int.init).flatMap(JourneyPage.init) ?? .color
        var chosen = LumenLaunchArgument.string("setup-palette").flatMap(NativePalette.init)
        var code = LumenLaunchArgument.string("setup-currency")
        var type = LumenLaunchArgument.string("setup-type").flatMap(AccountType.init)
        var name = LumenLaunchArgument.string("setup-name") ?? ""
        var opening = LumenLaunchArgument.string("setup-opening") ?? ""
        var date = Date()
        var rate = LumenLaunchArgument.string("setup-rate") ?? ""
        var price = LumenLaunchArgument.double("setup-price")
        var country = LumenLaunchArgument.string("setup-country") ?? ""
        var birthYear = LumenLaunchArgument.string("setup-year").flatMap(Int.init)
        var choice = LifeTableChoice.combined
        var follows = false
        var saving = false
        var failed = false
        var failsSave = LumenLaunchArgument.string("setup-fail") == "1"
        var profiled = LumenLaunchArgument.string("setup-profile") == "1"
        var finished = false
        private(set) var tables: [LifeTable] = []

        var palette: NativePalette { chosen ?? .slate }
        var progress: Double { Double(page.rawValue) / Double(JourneyPage.allCases.count - 1) }
        var skips: Bool { [.hour, .country, .birth, .life].contains(page) }
        var goesBack: Bool { ![.color, .opened, .hour, .ready].contains(page) && !saving }
        var thisYear: Int { Calendar(identifier: .gregorian).component(.year, from: Date()) }

        func money(_ text: String, _ locale: Locale) -> Money? {
            guard let currency = code.flatMap(Currency.init(supportedCode:)) else { return nil }
            let typed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            return LocalizedMoneyInput.money(typed.isEmpty ? "0" : typed, currency: currency, locale: locale)
        }

        func hourly(_ locale: Locale) -> Double {
            money(rate, locale).map { $0.amount.doubleApproximation } ?? 0
        }

        func step(_ locale: Locale) -> Double {
            let rough = max(hourly(locale) / 4, 0.01)
            let size = pow(10, floor(log10(rough)))
            return [1, 2, 5, 10].map { $0 * size }.first { $0 >= rough } ?? rough
        }

        func setPrice(_ value: Double, _ locale: Locale) {
            let step = step(locale)
            price = min(max((value / step).rounded(), 1), (Self.week * hourly(locale) / step).rounded(.down)) * step
        }

        func hours(_ locale: Locale) -> Double {
            let hourly = hourly(locale)
            return hourly > 0 ? (price ?? 0) / hourly : 0
        }

        func facts(_ locale: Locale) -> [String] {
            [
                code, name.isEmpty ? nil : name,
                hourly(locale) > 0 ? "\(shown(hourly(locale), locale)) / 1 h" : nil,
                profiled ? Localizer(locale: locale).country(country) : nil,
            ].compactMap(\.self)
        }

        func age() -> Int? { birthYear.map { max(thisYear - $0, 0) } }

        func estimate() -> LongevityEstimate? {
            guard let birthYear, !country.isEmpty else { return nil }
            let parts = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: Date())
            guard let year = parts.year, let month = parts.month, let day = parts.day,
                let today = try? FinancialDate(year: year, month: month, day: day)
            else { return nil }
            let profile = LongevityProfile(country: country, birthYear: birthYear, choice: choice)
            return try? LongevityEngine.estimate(profile: profile, tables: tables, models: [], on: today).get()
        }

        func loadTables() async {
            guard tables.isEmpty, let url = NativeLifeTables.resourceURL("LifeTables") else { return }
            tables = await Task.detached { (try? NativeLifeTables(data: Data(contentsOf: url)).tables) ?? [] }.value
        }

        func pose(_ locale: Locale) -> WeavePose {
            switch page {
            case .color:
                return .ribbons(chosen.flatMap(NativePalette.allCases.firstIndex(of:)) ?? -1)
            case .currency: return .rosette(code ?? "")
            case .place: return .account(type.flatMap { WeaveCurve(rawValue: $0.rawValue) } ?? .bank)
            case .balance:
                let amount = abs(money(opening, locale)?.amount.doubleApproximation ?? 0)
                return .level(min(log10(1 + amount) / 6, 1))
            case .opened: return .knot
            case .hour: return .week(hourly(locale) > 0 ? 1 : 0)
            case .price: return .week(hours(locale))
            case .country: return .ground
            case .birth: return .life(lived: Double(age() ?? 0), median: 0)
            case .life:
                let lived = Double(age() ?? 0)
                return .life(lived: lived, median: lived + Double(estimate()?.medianYears ?? 0))
            case .ready: return .current
            }
        }

        func blocked(_ locale: Locale) -> String? {
            switch page {
            case .currency: code == nil ? "Choose a currency." : nil
            case .place:
                type == nil
                    ? "Choose a type."
                    : name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Enter an account name." : nil
            case .balance: money(opening, locale) == nil ? "Enter the balance." : nil
            case .hour: hourly(locale) > 0 ? nil : "Enter an hourly rate."
            case .country: country.isEmpty ? "Select a country." : nil
            case .birth: birthYear == nil ? "Choose a birth year." : nil
            default: nil
            }
        }

        func go(to next: JourneyPage) {
            follows = false
            withAnimation(Motion.fade) { page = next }
        }

        func back() {
            guard let last = JourneyPage(rawValue: page.rawValue - 1) else { return }
            go(to: page == .country && rate.isEmpty ? .hour : last)
        }

        func skip() {
            if page == .hour {
                rate = ""
                go(to: .country)
            } else {
                profiled = false
                go(to: .ready)
            }
        }

        func advance(_ locale: Locale) async {
            guard blocked(locale) == nil, !saving else { return }
            switch page {
            case .balance: await save()
            case .hour:
                setPrice(hourly(locale) * 1.6, locale)
                go(to: .price)
            case .life:
                profiled = true
                go(to: .ready)
            case .ready: withAnimation(Motion.fade) { finished = true }
            default: if let next = JourneyPage(rawValue: page.rawValue + 1) { go(to: next) }
            }
        }

        private func save() async {
            saving = true
            defer { saving = false }
            do { try await Task.sleep(for: .milliseconds(400)) } catch { return }
            withAnimation(Motion.fade) { failed = failsSave }
            failsSave = false
            if !failed { go(to: .opened) }
        }
    }

    public struct NativeSetupJourney: View {
        @State private var journey = SetupJourney()

        public init() {}

        public var body: some View {
            Group {
                if journey.finished {
                    ContentUnavailableView {
                        Text(verbatim: "Overview opens here")
                    } description: {
                        Text(verbatim: "Development preview only. Nothing was saved.")
                    } actions: {
                        Button {
                            journey = SetupJourney()
                            journey.page = .color
                        } label: {
                            Text(verbatim: "Start again")
                        }
                        .buttonStyle(.actionCapsule)
                    }
                    .background(Lumen.page)
                } else {
                    JourneyShell()
                }
            }
            .environment(journey)
            .environment(\.nativePalette, journey.palette)
            .tint(ShellTint.color(for: journey.palette))
            .nativeResultHaptic(.success, when: journey.page == .opened)
            .task { await journey.loadTables() }
        }
    }

    private struct JourneyShell: View {
        @State private var contentHeight = 0.0
        @State private var position = ScrollPosition(edge: .top)
        @FocusState private var typing: JourneyPage?
        @Environment(SetupJourney.self) private var journey
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize

        private var turn: AnyTransition {
            .asymmetric(
                insertion: .opacity.animation(Motion.fade.delay(Motion.seconds(Motion.fast))),
                removal: .opacity.animation(Motion.settle(Motion.fast)))
        }

        var body: some View {
            NavigationStack {
                GeometryReader { geometry in
                    ScrollView {
                        VStack(spacing: 0) {
                            JourneyStage()
                                .frame(
                                    height: max(
                                        geometry.size.height - contentHeight, textSize.isAccessibilitySize ? 140 : 120))
                                .clipped()
                            VStack(alignment: .leading, spacing: 20) {
                                JourneyWords()
                                JourneyAnswer(typing: $typing)
                                if textSize.isAccessibilitySize { JourneyDock { typing = nil } }
                            }
                            .id(journey.page).transition(turn)
                            .padding(.horizontal, Lumen.pageMargin).padding(.vertical, 12)
                            .frame(maxWidth: 560).frame(maxWidth: .infinity)
                            .onGeometryChange(for: Double.self) { $0.size.height } action: { contentHeight = $0 }
                        }
                    }
                    .scrollPosition($position)
                    .onChange(of: journey.page) { position.scrollTo(edge: .top) }
                    .scrollBounceBehavior(.basedOnSize)
                    .scrollDismissesKeyboard(.interactively)
                }
                .background(Lumen.page)
                .safeAreaBar(edge: .bottom) {
                    if !textSize.isAccessibilitySize { JourneyDock { typing = nil }.padding(.horizontal) }
                }
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    if journey.goesBack {
                        ToolbarItem(placement: .topBarLeading) {
                            Button {
                                typing = nil
                                journey.back()
                            } label: {
                                Label { Text.shell("Back") } icon: { Image(systemName: "chevron.backward") }
                            }
                        }
                    }
                    ToolbarItem(placement: .principal) { JourneyProgress(progress: journey.progress) }
                    if journey.skips {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button {
                                typing = nil
                                journey.skip()
                            } label: {
                                Text.shell("Skip")
                            }
                        }
                    }
                }
            }
        }
    }

    private struct JourneyProgress: View {
        let progress: Double
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(SetupJourney.self) private var journey

        var body: some View {
            Capsule().fill(Color.primary.opacity(0.16)).frame(width: 132, height: 3)
                .overlay(alignment: .leading) {
                    Capsule().fill(.tint).frame(width: max(132 * progress, 6), height: 3)
                }
                .animation(reduceMotion ? nil : Motion.lumen, value: progress)
                .accessibilityElement()
                .accessibilityLabel(
                    Text.shell("\(journey.page.rawValue + 1) of \(JourneyPage.allCases.count)"))
        }
    }

    private struct JourneyDock: View {
        let leave: () -> Void
        @Environment(SetupJourney.self) private var journey
        @Environment(\.locale) private var locale
        @Environment(\.nativePalette) private var palette

        private var key: LocalizedStringKey {
            switch journey.page {
            case .balance: "Create account"
            case .life: "Save"
            case .ready: "Open Overview"
            default: "Continue"
            }
        }

        var body: some View {
            let reason = journey.blocked(locale)
            VStack(spacing: 8) {
                if let reason {
                    Text(verbatim: reason).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                }
                Button {
                    leave()
                    Task { await journey.advance(locale) }
                } label: {
                    Text.shell(key).font(Font.allo(.body, weight: .medium)).foregroundStyle(ShellTint.ink(for: palette))
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                .lumenPrimaryAction().disabled(reason != nil || journey.saving)
                .accessibilityIdentifier("setup.journey.next")
            }
            .padding(.vertical).frame(maxWidth: 528)
        }
    }
#endif
