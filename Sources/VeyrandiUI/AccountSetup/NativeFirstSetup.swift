#if os(iOS)
    import Foundation
    import Observation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    @MainActor
    @Observable
    final class SetupFlow {
        let account: NativeAccountDraft
        let now: Date
        private(set) var route: SetupRoute
        private(set) var page: SetupPage
        var chosen: NativePalette?
        var rate = "" { didSet { if rate != oldValue { problem = nil } } }
        var price: SetupPrice?
        var life = NativeLongevityDraft(profile: nil, locale: .current) {
            didSet { if life != oldValue { problem = nil } }
        }
        var follows = false
        var isWorking = false
        var problem: LocalizedStringKey?
        @ObservationIgnored var isSettled = true

        init(route: SetupRoute, now: Date) {
            self.route = route
            self.now = now
            account = NativeAccountDraft(now: now)
            page = route.pages[0]
        }

        var thisYear: Int { Calendar(identifier: .gregorian).component(.year, from: now) }
        var birthYear: Int? { Int(life.birthYear) }
        var age: Int? { birthYear.map { max(thisYear - $0, 0) } }

        func setAge(_ age: Int) { life.birthYear = String(thisYear - min(max(age, 0), LifeTable.maximumEntryAge)) }

        func hourly(_ locale: Locale) -> Money? {
            let setting = NativePurchaseAmountInput.setting(rate, currency: account.currency, locale: locale)
            if case .value(let money) = setting { return money }
            return nil
        }

        func estimate(_ longevity: NativeLongevitySession?) -> Result<LongevityEstimate, LongevityGap> {
            guard let longevity, let profile = life.profile(in: .current),
                let today = NativeLongevityModel.day(now, in: .current)
            else { return .failure(.noProfile) }
            return longevity.model.estimate(for: profile, on: today)
        }

        func blocked(_ locale: Locale) -> LocalizedStringKey? {
            switch page {
            case .currency: account.currency == nil ? "Choose a currency." : nil
            case .place: account.type == nil ? "Choose a type." : account.isNamed ? nil : "Enter an account name."
            case .balance: account.blocked(locale)
            case .hour: hourly(locale) == nil ? "Enter an amount." : nil
            case .country: life.country.isEmpty ? "Select a country." : nil
            case .birth: birthYear == nil ? "Enter a birth year that gives an age from 0 to 110." : nil
            default: nil
            }
        }

        func follow(_ next: SetupRoute) {
            guard page.rawValue <= SetupPage.opened.rawValue else { return }
            route = next
            if !next.pages.contains(page) { page = next.pages[0] }
        }

        func go(to next: SetupPage?) {
            guard let next, next != page else { return }
            follows = false
            problem = nil
            isSettled = false
            page = next
        }
    }

    struct NativeFirstSetup: View {
        let personal: Bool
        @Binding var finishing: Bool
        @State private var flow: SetupFlow
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativePurchases) private var purchases
        @Environment(\.nativeLongevity) private var longevity

        init(personal: Bool, now: Date, finishing: Binding<Bool>) {
            self.personal = personal
            _finishing = finishing
            _flow = State(initialValue: SetupFlow(route: SetupRoute(personal: personal), now: now))
        }

        private var route: SetupRoute {
            SetupRoute(
                personal: personal, asksRate: purchases?.loaded == true,
                asksLife: longevity?.model.offersProfile == true)
        }

        var body: some View {
            SetupShell(finishing: $finishing)
                .environment(flow)
                .nativeResultHaptic(.success, when: flow.page == .opened)
                .onChange(of: route, initial: true) { flow.follow(route) }
                .onChange(of: ledger.book?.accounts.count) { followBook() }
                .onDisappear { Task { await flow.account.release(in: ledger) } }
        }

        private func followBook() {
            guard let accounts = ledger.book?.accounts, !accounts.isEmpty,
                flow.page.rawValue < SetupPage.opened.rawValue
            else { return }
            if finishing, accounts.contains(where: { $0.id == flow.account.accountID }) {
                flow.go(to: .opened)
            } else {
                finishing = false
            }
        }
    }

    private struct SetupShell: View {
        @Binding var finishing: Bool
        @State private var contentHeight = 0.0
        @State private var position = ScrollPosition(edge: .top)
        @FocusState private var typing: SetupPage?
        @AccessibilityFocusState private var titled: SetupPage?
        @Environment(SetupFlow.self) private var flow
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeCurrencySession) private var currencies
        @Environment(\.nativePurchases) private var purchases
        @Environment(\.nativeLongevity) private var longevity
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.verticalSizeClass) private var height

        private var turn: AnyTransition {
            .asymmetric(
                insertion: .opacity.animation(Motion.fade.delay(Motion.seconds(Motion.fast))),
                removal: .opacity.animation(Motion.settle(Motion.fast)))
        }

        private var isBeside: Bool { height == .compact && !textSize.isAccessibilitySize }

        private var isDocked: Bool { !textSize.isAccessibilitySize && !isBeside }

        private var locked: Bool { flow.isWorking || ledger.isSaving || ledger.failure == .unknownOutcome }

        var body: some View {
            NavigationStack {
                let sides = isBeside ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
                sides {
                    page.safeAreaBar(edge: .bottom) { if isDocked { dock.padding(.horizontal) } }
                    if isBeside {
                        VStack(spacing: 8) {
                            SetupStage().clipped()
                            dock
                        }
                    }
                }
                .background(Lumen.page)
                .animation(Motion.fade, value: flow.page)
                .toolbarTitleDisplayMode(.inline)
                .toolbar { bar }
            }
        }

        private var page: some View {
            GeometryReader { geometry in
                ScrollView {
                    VStack(spacing: 0) {
                        if !isBeside {
                            let least = textSize.isAccessibilitySize ? 140.0 : typing == nil ? 96 : 24
                            SetupStage().frame(height: max(geometry.size.height - contentHeight, least))
                                .clipped()
                        }
                        VStack(alignment: .leading, spacing: 20) {
                            SetupWords(page: flow.page, titled: $titled)
                            SetupAnswer(page: flow.page, typing: $typing).disabled(locked)
                            if let problem = flow.problem {
                                Text.shell(problem).font(Font.allo(.body))
                                    .accessibilityIdentifier("native.setup.problem")
                            }
                            if flow.page == .balance { NativeSetupFailure().font(Font.allo(.body)) }
                            if textSize.isAccessibilitySize { dock }
                        }
                        .id(flow.page).transition(turn)
                        .padding(.horizontal, Lumen.pageMargin).padding(.vertical, 12)
                        .frame(maxWidth: 560).frame(maxWidth: .infinity)
                        .onGeometryChange(for: Double.self) {
                            $0.size.height
                        } action: {
                            contentHeight = $0
                        }
                    }
                }
                .scrollPosition($position)
                .defaultScrollAnchor(typing == nil || !isDocked ? nil : .bottom, for: .sizeChanges)
                .onChange(of: flow.page) {
                    position.scrollTo(edge: .top)
                    titled = flow.page
                }
                .task(id: flow.page) {
                    do { try await Task.sleep(for: Motion.medium) } catch { return }
                    flow.isSettled = true
                }
                .scrollBounceBehavior(.basedOnSize)
                .scrollDismissesKeyboard(.interactively)
                .accessibilityIdentifier("native.setup.page")
            }
        }

        private var dock: some View {
            SetupDock(locked: locked) {
                typing = nil
                Task { await advance() }
            }
        }

        @ToolbarContentBuilder private var bar: some ToolbarContent {
            if !locked, let last = flow.route.previous(before: flow.page, hasPrice: flow.price != nil) {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        typing = nil
                        flow.go(to: last)
                    } label: {
                        Label {
                            Text.shell("Back")
                        } icon: {
                            Image(systemName: "chevron.backward")
                        }
                    }
                    .accessibilityIdentifier("native.setup.back")
                }
            }
            ToolbarItem(placement: .principal) { SetupProgress() }
            if flow.route.skipped(flow.page) != nil {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        typing = nil
                        Task { await skip() }
                    } label: {
                        Text.shell("Skip")
                    }
                    .disabled(locked)
                    .accessibilityIdentifier("native.setup.skip")
                }
            }
        }

        private func advance() async {
            guard flow.isSettled, flow.blocked(locale) == nil, !locked else { return }
            flow.isWorking = true
            defer { flow.isWorking = false }
            switch flow.page {
            case .currency: await saveCurrency()
            case .balance: await saveAccount()
            case .hour:
                guard let hourly = flow.hourly(locale), await saveRate(hourly) else { return }
                if flow.price?.rate != hourly { flow.price = SetupPrice(rate: hourly) }
                flow.go(to: flow.price == nil ? flow.route.skipped(.hour) : .price)
            case .life: await saveLife()
            case .ready: withAnimation(Motion.fade) { finishing = false }
            default: flow.go(to: flow.route.next(after: flow.page))
            }
        }

        private func skip() async {
            guard flow.isSettled, !locked else { return }
            flow.isWorking = true
            defer { flow.isWorking = false }
            let next = flow.route.skipped(flow.page)
            if flow.page == .hour {
                if flow.price != nil, await !saveRate(nil) { return }
                flow.rate = ""
                flow.price = nil
            } else {
                if longevity?.model.saveFailed == true { await longevity?.reload() }
                await longevity?.answerOffer()
            }
            flow.go(to: next)
        }

        private func saveCurrency() async {
            guard let currency = flow.account.currency else { return }
            if currencies?.hasLoaded == false { await currencies?.load() }
            if await currencies?.chooseReportingCurrency(currency) == true {
                flow.go(to: flow.route.next(after: .currency))
            } else {
                flow.problem = "The reporting currency could not be saved. Your choice is kept. Try again."
            }
        }

        private func saveAccount() async {
            finishing = flow.route.personal
            let saved = await flow.account.save(in: ledger, locale: locale)
            if !saved, ledger.failure != .unknownOutcome { finishing = false }
        }

        private func saveRate(_ rate: Money?) async -> Bool {
            guard purchases?.book.settings.payPerHour != rate else { return true }
            if await purchases?.update({ $0.settings.payPerHour = rate }) == true { return true }
            flow.problem = "The change could not be saved. Try again."
            return false
        }

        private func saveLife() async {
            guard let longevity else { return }
            if longevity.model.saveFailed { await longevity.reload() }
            if let invalid = await flow.life.save(in: longevity, now: longevity.instant(nil), locale: locale) {
                flow.problem = invalid.message
            } else if longevity.model.saveFailed {
                flow.problem = "The change could not be saved. Try again."
            } else {
                flow.go(to: .ready)
            }
        }
    }

    private struct SetupProgress: View {
        @Environment(SetupFlow.self) private var flow
        @Environment(\.locale) private var locale
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            let progress = flow.route.progress(of: flow.page)
            let step = ((flow.route.pages.firstIndex(of: flow.page) ?? 0) + 1).formatted(.number.locale(locale))
            let count = flow.route.pages.count.formatted(.number.locale(locale))
            Capsule().fill(Color.primary.opacity(0.16)).frame(width: 132, height: 3)
                .overlay(alignment: .leading) {
                    Capsule().fill(.tint).frame(width: max(132 * progress, 6), height: 3)
                }
                .animation(reduceMotion ? nil : Motion.lumen, value: progress)
                .frame(height: 44).contentShape(.rect)
                .accessibilityElement()
                .accessibilityLabel(Text.shell("\(step) of \(count)"))
                .accessibilityIdentifier("native.setup.progress")
        }
    }

    private struct SetupDock: View {
        let locked: Bool
        let advance: () -> Void
        @Environment(SetupFlow.self) private var flow
        @Environment(\.nativeLongevity) private var longevity
        @Environment(\.locale) private var locale
        @Environment(\.nativePalette) private var palette

        private var key: LocalizedStringKey {
            switch flow.page {
            case .balance: "Create account"
            case .life: "Save"
            case .ready: "Open Overview"
            default: "Continue"
            }
        }

        var body: some View {
            let reason = flow.blocked(locale)
            let note = reason ?? flow.fact(longevity)
            let identifier = flow.page == .balance ? "native.setup.save" : "native.setup.continue"
            VStack(spacing: 8) {
                if !flow.page.notes.isEmpty {
                    ZStack(alignment: .bottom) {
                        ForEach(flow.page.notes.enumerated(), id: \.offset) { Text.shell($0.element) }
                            .hidden().accessibilityHidden(true)
                        if let note, !locked { Text.shell(note).accessibilityIdentifier("\(identifier).reason") }
                    }
                    .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                }
                Button(action: advance) {
                    Text.shell(key).font(Font.allo(.body, weight: .medium)).foregroundStyle(ShellTint.ink(for: palette))
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                .lumenPrimaryAction().disabled(reason != nil || locked)
                .accessibilityIdentifier(identifier)
            }
            .padding(.vertical).frame(maxWidth: 528)
        }
    }
#endif
