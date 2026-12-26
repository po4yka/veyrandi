#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    extension Locale {
        func currencySymbol(
            _ code: String, _ presentation: CurrencyFormatStyleConfiguration.Presentation = .narrow
        ) -> String {
            zero(code, presentation).filter {
                !$0.isNumber && !$0.isWhitespace && !$0.unicodeScalars.contains(where: \.properties.isBidiControl)
            }
        }

        func currencySymbolLeads(_ code: String) -> Bool {
            zero(code, .standard).first { $0.isNumber || $0.isLetter || $0.isCurrencySymbol }?.isNumber == false
        }

        private func zero(_ code: String, _ presentation: CurrencyFormatStyleConfiguration.Presentation) -> String {
            let style = Decimal.FormatStyle.Currency(code: code, locale: self).presentation(presentation)
            return Decimal.zero.formatted(style.precision(.fractionLength(0)))
        }
    }

    extension SetupFlow {
        func facts(_ longevity: NativeLongevitySession?, _ locale: Locale, hidden: Bool) -> [String] {
            let text = Localizer(locale: locale)
            return [
                account.code, account.saved.map { NativeNameMask.name($0.name, hidden: hidden) },
                hidden ? nil : price.map { text("\(text.money($0.rate)) an hour") },
                longevity?.model.profile.map { text.country($0.country) },
            ].compactMap(\.self)
        }

        fileprivate func pose(_ longevity: NativeLongevitySession?, _ locale: Locale) -> WeavePose {
            let fixed: [SetupPage: WeavePose] = [.opened: .knot, .country: .ground, .ready: .current]
            switch page {
            case .color: return .ribbons(chosen.flatMap(NativePalette.allCases.firstIndex(of:)) ?? -1)
            case .currency: return .rosette(account.code ?? "")
            case .place: return .account(account.curve)
            case .balance:
                let size = abs(account.balance(locale)?.amount.doubleApproximation ?? 0)
                return .level(min(log10(1 + size) / 6, 1))
            case .hour: return .week(hourly(locale) == nil ? 0 : 1)
            case .price: return .week(price?.lines ?? 0)
            case .birth, .life:
                let lived = Double(age ?? 0)
                guard page == .life, case .success(let estimate) = estimate(longevity) else {
                    return .life(lived: lived, median: 0)
                }
                return .life(lived: lived, median: lived + Double(estimate.medianYears))
            default: return fixed[page] ?? .current
            }
        }
    }

    struct SetupStage: View {
        @Environment(SetupFlow.self) private var flow
        @Environment(\.nativeLongevity) private var longevity
        @Environment(\.locale) private var locale
        @Environment(\.layoutDirection) private var direction
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            GeometryReader { geometry in
                let pose = flow.pose(longevity, locale)
                ZStack {
                    WeaveStage(pose: pose, follows: flow.follows)
                    overlay(geometry.size, Weave(pose: pose, size: geometry.size))
                }
                .contentShape(.rect)
                .highPriorityGesture(drag(geometry.size), isEnabled: flow.page == .price || flow.page == .birth)
            }
            .nativeScrubHaptic(flow.page == .price ? flow.price.map { Int($0.lines) } : flow.birthYear)
        }

        @ViewBuilder private func overlay(_ size: CGSize, _ weave: Weave) -> some View {
            switch flow.page {
            case .currency:
                if let code = flow.account.code {
                    Text(verbatim: locale.currencySymbol(code))
                        .font(Lumen.figureFont(76, weight: .bold, relativeTo: .largeTitle))
                        .lineLimit(1).minimumScaleFactor(0.7)
                        .frame(width: min(size.width, size.height) * 0.44, height: min(size.width, size.height) * 0.4)
                        .dynamicTypeSize(.large)
                        .id(code).transition(.opacity).animation(Motion.fade, value: code)
                        .accessibilityHidden(true)
                }
            case .opened: SetupKnotRing()
            case .country: SetupScene(country: flow.life.country, size: size)
            case .birth, .life: SetupStitches().transition(.opacity)
            case .ready: if !textSize.isAccessibilitySize { beads(size, weave) }
            default: EmptyView()
            }
        }

        private func beads(_ size: CGSize, _ weave: Weave) -> some View {
            let facts = flow.facts(longevity, locale, hidden: hidden)
            return ForEach(facts.indices, id: \.self) { index in
                let place = [0.23, 0.42, 0.68, 0.76][index]
                SetupBead(text: facts[index], delay: Motion.seconds(Motion.long + Motion.fast * index))
                    .frame(maxWidth: 2 * size.width * min(place, 1 - place) - 32)
                    .position(Weave.point(weave.thread([5, 25, 15, 35][index]).points, at: place))
            }
        }

        private func drag(_ size: CGSize) -> some Gesture {
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    flow.follows = true
                    if flow.page == .price {
                        let part = (size.height * 0.97 - value.location.y) / (size.height * 0.94)
                        flow.price?.move(toLines: min(max(part, 0), 1) * Double(SetupPrice.week))
                    } else {
                        let inset = max(20, (size.width - 520) / 2)
                        let place = min(max((value.location.x - inset) / (size.width - 2 * inset), 0), 0.999)
                        let column = Int((direction == .rightToLeft ? 1 - place : place) * 10)
                        let row = min(max(Int(value.location.y / size.height * 10), 0), 9)
                        flow.setAge(row * 10 + column + 1)
                    }
                }
                .onEnded { _ in flow.follows = false }
        }
    }

    private struct SetupKnotRing: View {
        @State private var drawn = false
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            Circle().trim(from: 0, to: drawn ? 1 : 0)
                .stroke(.tint, style: StrokeStyle(lineWidth: LumenThreadPaint.line + 0.2, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .background { Circle().fill(Lumen.page).opacity(drawn ? 1 : 0) }
                .overlay { Circle().fill(.tint).padding(12).scaleEffect(drawn ? 1 : 0.5).opacity(drawn ? 1 : 0) }
                .frame(width: 44, height: 44)
                .onAppear {
                    let wait = Motion.seconds(Motion.medium * 2)
                    withAnimation(
                        reduceMotion ? Motion.settle(Motion.reduced) : Motion.settle(Motion.long).delay(wait)
                    ) { drawn = true }
                }
                .accessibilityHidden(true)
        }
    }

    private struct SetupStitches: View {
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

    private struct SetupBead: View {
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

    private struct SetupScene: View {
        let country: String
        let size: CGSize
        @State private var staged: String?
        @State private var raised = false
        @State private var travel = 0.0
        @ScaledMetric(relativeTo: .body) private var line = LumenThreadPaint.line
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.colorScheme) private var scheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.nativePalette) private var palette

        private var frame: CGSize {
            let scene = NativeCountryScene.size
            let scale = min(size.width / scene.width, size.height * 0.76 / scene.height)
            return CGSize(width: scene.width * scale, height: scene.height * scale)
        }

        private var ink: NativeCountryInk {
            let thread = LumenThreadPaint(
                tint: Lumen.tint(palette), dark: scheme == .dark, plain: contrast == .increased, line: line)
            return NativeCountryInk(
                palette: palette, dark: thread.dark,
                line: thread.weight() * NativeCountryScene.size.height / frame.height)
        }

        var body: some View {
            ZStack(alignment: .bottomTrailing) {
                Color.clear
                if let staged {
                    NativeCountrySceneView(
                        scene: .of(staged), ink: ink, raised: raised, travel: travel, still: reduceMotion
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
                    staged = country
                    travel = 0
                    try await Task.sleep(for: Motion.stagger)
                    raised = true
                    withAnimation(Motion.settle(Motion.lumenDuration * 2.4)) { travel = 1 }
                } catch { return }
            }
        }
    }
#endif
