#if DEBUG && os(iOS)
    import Combine
    public import SwiftUI
    import UIKit
    import VeyrandiCore
    import VeyrandiPresentation

    private enum LumenOpticsVariant: Int, CaseIterable, Identifiable {
        case today
        case optics

        var id: Int { rawValue }
        var title: String { self == .today ? "Today" : "Optics" }
    }

    public struct LumenOpticsGallery: View {
        public init(motion: (any LumenOpticsMotion)? = nil) {
            _responses = State(initialValue: LumenOpticsResponses(motion: motion))
        }

        @State private var variant = LumenOpticsVariant(rawValue: Int(Self.argument("variant") ?? 1)) ?? .optics
        @State private var mood = Self.moods[min(max(Int(Self.argument("mood") ?? 0), 0), 2)]
        @State private var lines = Self.argument("lines") == 1
        @State private var tilts = Self.argument("tilt") != 0
        @State private var day = LumenOpticsDay(rawValue: Int(Self.argument("day") ?? 3)) ?? .both
        @State private var knobs = Self.tuning
        @State private var responses: LumenOpticsResponses
        @State private var position = ScrollPosition()
        @State private var onScreen = false
        @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        @State private var loop = LumenLoop()
        @State private var clock = LumenClock()
        @Environment(\.self) private var environment
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.displayScale) private var displayScale
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.scenePhase) private var scenePhase
        @Environment(\.nativePalette) private var palette

        private static let moods: [LumenMood] = [.surplus, .deficit, .neutral]
        private static let glide = 6.0
        private static let travel = 350.0

        private static var tuning: [String: Double] {
            var values: [String: Double] = [:]
            let names = [
                "edge", "decay", "rays", "strength", "lift", "stops", "glow", "haze", "level", "grain", "even",
            ]
            for name in names { values[name] = argument(name) }
            return values
        }

        private static func argument(_ name: String) -> Double? {
            LumenLaunchArgument.double("light-optics-\(name)")
        }

        public var body: some View {
            GeometryReader { proxy in
                let light = light(top: proxy.safeAreaInsets.top)
                ZStack(alignment: .top) {
                    (light.map { Color($0.page) } ?? Lumen.page).ignoresSafeArea()
                    if let light {
                        LumenOpticsBackdrop(light: light)
                    } else {
                        LumenBackdrop(mood: mood, animated: runs)
                    }
                    ScrollView {
                        LumenOpticsSample(mood: mood)
                            .padding(.horizontal, Lumen.pageMargin)
                            .padding(.bottom, 32)
                    }
                    .scrollPosition($position)
                }
                .background {
                    LumenClockSource(clock: clock, paused: !runs) { _ in Color.clear }
                    if Self.argument("autoscroll") == 1 {
                        TimelineView(.animation(paused: !runs)) { context in
                            let turn = context.date.timeIntervalSinceReferenceDate / Self.glide * 2 * Double.pi
                            Color.clear.onChange(of: context.date) {
                                position.scrollTo(y: Self.travel * (1 - cos(turn)))
                            }
                        }
                    }
                }
                .environment(\.lumenOpticsLight, light)
                .environment(\.lumenOpticsResponses, responses)
                .environment(\.lumenClock, clock)
            }
            .safeAreaInset(edge: .bottom) {
                if Self.argument("bare") != 1 { controls }
            }
            .preferredColorScheme(Self.argument("dark") == 1 ? .dark : nil)
            .allowedDynamicRange(day.isBright ? .constrainedHigh : .standard)
            .onAppear {
                onScreen = true
                hold()
                if let offset = Self.argument("scroll") { position.scrollTo(y: offset) }
            }
            .onDisappear {
                onScreen = false
                responses.stop()
            }
            .onChange(of: runs, initial: true) {
                loop.set(running: runs, at: .now)
                clock.driven = runs
            }
            .onChange(of: moves, initial: true) { _, moves in
                if !moves {
                    responses.stop()
                } else if let held = Self.heldTilt {
                    responses.hold(held)
                } else {
                    responses.start()
                }
            }
            .onReceive(
                NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange).receive(
                    on: DispatchQueue.main)
            ) { _ in
                lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
            }
        }

        private var runs: Bool {
            LumenLoop.Conditions(
                onScreen: onScreen, sceneActive: scenePhase == .active, covered: false, reduceMotion: reduceMotion,
                lowPower: lowPower, hot: false
            ).runs
        }

        private var moves: Bool { tilts && runs }

        private static var heldTilt: SIMD2<Double>? {
            guard argument("tilt-x") != nil || argument("tilt-y") != nil else { return nil }
            return SIMD2(argument("tilt-x") ?? 0, argument("tilt-y") ?? 0)
        }

        private func hold() {
            if let across = Self.argument("touch-x"), let down = Self.argument("touch-y") {
                responses.heldTouch = SIMD4(across, down, Self.argument("touch-age") ?? 0.2, 1)
            }
        }

        private var controls: some View {
            VStack(spacing: 8) {
                Picker(selection: $variant) {
                    ForEach(LumenOpticsVariant.allCases) { Text(verbatim: $0.title).tag($0) }
                } label: {
                    Text(verbatim: "Variant")
                }
                .accessibilityIdentifier("optics.variant")
                HStack(spacing: 8) {
                    Picker(selection: $mood) {
                        ForEach(Self.moods, id: \.self) { Text(verbatim: Self.title($0)).tag($0) }
                    } label: {
                        Text(verbatim: "Mood")
                    }
                    .accessibilityIdentifier("optics.mood")
                    Toggle(isOn: $lines) { Text(verbatim: "Lines") }
                        .toggleStyle(.button)
                        .frame(minHeight: 44)
                        .disabled(LumenOpticsPalette.lines(mood, dark: colorScheme == .dark) == nil)
                        .accessibilityLabel(Text(verbatim: "Aurora line colors"))
                        .accessibilityIdentifier("optics.lines")
                    Toggle(isOn: $tilts) { Text(verbatim: "Tilt") }
                        .toggleStyle(.button)
                        .frame(minHeight: 44)
                        .accessibilityLabel(Text(verbatim: "Response to the tilt of the device"))
                        .accessibilityIdentifier("optics.tilt")
                }
                LumenOpticsKnobs(values: $knobs, dark: colorScheme == .dark)
                if colorScheme == .light {
                    Picker(selection: $day) {
                        ForEach(LumenOpticsDay.allCases) { Text(verbatim: $0.title).tag($0) }
                    } label: {
                        Text(verbatim: "Light appearance")
                    }
                    .accessibilityIdentifier("optics.day")
                    TimelineView(.periodic(from: .now, by: 1)) { _ in
                        let low = light(top: 0)?.brightIsLight == false
                        Text(verbatim: Self.headroom + (low ? " · light is darker than the page" : ""))
                            .font(Font.allo(.footnote))
                            .foregroundStyle(low ? Lumen.overspend : Lumen.secondaryInk)
                    }
                }
            }
            .pickerStyle(.segmented)
            .padding(12)
            .lumenFloating(.block)
            .padding(.horizontal, 16)
            .padding(.bottom, 4)
        }

        private static var headroom: String {
            let screens = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.screen }
            guard let screen = screens.first else { return "HDR –" }
            let now = Double(screen.currentEDRHeadroom).formatted(.number.precision(.fractionLength(2)))
            let most = Double(screen.potentialEDRHeadroom).formatted(.number.precision(.fractionLength(1)))
            return "HDR \(now) of \(most)"
        }

        private static func title(_ mood: LumenMood) -> String {
            switch mood {
            case .surplus: "Surplus"
            case .deficit: "Deficit"
            case .neutral: "Neutral"
            case .life: "Life time"
            }
        }

        private func light(top: Double) -> LumenOpticsLight? {
            guard variant == .optics else { return nil }
            let recipe = LumenOpticsRecipe(
                mood: mood, lines: lines, day: day, dark: colorScheme == .dark, tuning: knobs, hasRange: !lowPower,
                palette: palette, environment: environment)
            var light = recipe.light(
                place: LumenOpticsPlace(top: top), scale: displayScale, still: reduceMotion, paused: !runs)
            light.loop = loop
            return light
        }
    }

    private struct LumenOpticsKnobs: View {
        @Binding var values: [String: Double]
        let dark: Bool

        var body: some View {
            HStack(spacing: 12) {
                knob("Light", key: "strength", in: 0.5...8, step: 0.5, start: LumenOpticsLook.strength(dark: dark))
                knob("Rays", key: "rays", in: 0...1, step: 0.1, start: LumenOpticsLook.rays(dark: dark))
            }
            if dark {
                knob("Glow", key: "glow", in: 1...6, step: 0.25, start: LumenOpticsLook.glow(dark: dark))
            } else {
                HStack(spacing: 12) {
                    knob("White", key: "lift", in: 0...1, step: 0.05, start: LumenOpticsRecipe.brightLift)
                    knob("HDR", key: "stops", in: 0...2, step: 0.1, start: LumenOpticsRecipe.brightStops)
                }
            }
        }

        private func knob(
            _ title: String, key: String, in range: ClosedRange<Double>, step: Double, start: Double
        ) -> some View {
            let value = Binding {
                values[key] ?? start
            } set: {
                values[key] = $0
            }
            return VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: "\(title) \(value.wrappedValue.formatted(.number.precision(.fractionLength(2))))")
                    .font(Font.allo(.footnote).monospacedDigit())
                    .foregroundStyle(Lumen.secondaryInk)
                Slider(value: value, in: range, step: step) { Text(verbatim: title) }
                    .accessibilityIdentifier("optics.\(key)")
            }
        }
    }

    private struct LumenOpticsSample: View {
        let mood: LumenMood

        var body: some View {
            VStack(alignment: .leading, spacing: Lumen.cardGap) {
                Text(verbatim: "Overview")
                    .font(Lumen.figureFont(34, weight: .bold, relativeTo: .largeTitle))
                    .padding(.top, 56)
                HStack(spacing: 24) {
                    Text(verbatim: "September").font(Font.allo(.body, weight: .medium))
                    Text(verbatim: "August").foregroundStyle(Lumen.secondaryInk)
                    Text(verbatim: "July").foregroundStyle(Lumen.secondaryInk)
                }
                .padding(.bottom, 24)
                hero
                card("Cash flow", symbol: "chart.bar") {
                    LumenMoneyText(money: Self.money("59.62"), size: .card)
                    LumenOpticsBars()
                }
                HStack(spacing: Lumen.cardGap) {
                    tile("Week", period: "21–24 Sep", amount: "190.72")
                    tile("Top spending", period: "Housing", amount: "752.50")
                }
                .fixedSize(horizontal: false, vertical: true)
                card("Accounts", symbol: "wallet.bifold") {
                    row("Main account", amount: "8420.10")
                    row("Savings", amount: "5120.00")
                    row("Cash", amount: "261.40")
                }
                card("Upcoming", symbol: "calendar") {
                    row("Rent", amount: "-752.50")
                    row("Internet", amount: "-29.90")
                    row("Insurance", amount: "-84.00")
                    row("Gym", amount: "-35.00")
                }
                card("Budgets", symbol: "gauge.with.dots.needle.50percent") {
                    row("Groceries", amount: "312.40")
                    row("Transport", amount: "64.00")
                    row("Leisure", amount: "118.30")
                }
            }
        }

        private var hero: some View {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: "Difference · 1–24 Sep").font(Font.allo(.subheadline)).foregroundStyle(
                    Lumen.secondaryInk)
                LumenMoneyText(money: Self.money(amount), size: .hero, signed: true)
                LumenHeroCurrent(lit: mood == .surplus ? 14 : 3, mood: mood, refill: 0).padding(.top, 12)
                Text(verbatim: "You earned 3 410,00 € and spent an estimated 1 430,97 €.")
                    .font(Font.allo(.body, weight: .medium))
                    .foregroundStyle(Lumen.secondaryInk)
                    .padding(.top, 12)
            }
            .padding(.bottom, 12)
        }

        private var amount: String {
            switch mood {
            case .surplus: "1979.03"
            case .deficit: "-412.80"
            case .neutral, .life: "0"
            }
        }

        private func card(_ title: String, symbol: String, @ViewBuilder content: () -> some View) -> some View {
            VStack(alignment: .leading, spacing: 12) {
                Label(title, systemImage: symbol).font(Font.allo(.body, weight: .medium))
                content()
            }
            .lumenOpticsCard()
        }

        private func tile(_ title: String, period: String, amount: String) -> some View {
            VStack(alignment: .leading, spacing: 8) {
                Text(verbatim: title).font(Font.allo(.body, weight: .medium))
                Text(verbatim: period).font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                LumenMoneyText(money: Self.money(amount), size: .card)
            }
            .lumenOpticsCard(padding: 16)
        }

        private func row(_ name: String, amount: String) -> some View {
            HStack {
                Text(verbatim: name)
                Spacer(minLength: 12)
                LumenMoneyText(money: Self.money(amount), size: .row)
            }
            .frame(minHeight: 32)
        }

        private static func money(_ text: String) -> Money? {
            do {
                return try Money(text, currency: Currency(code: "EUR"))
            } catch {
                return nil
            }
        }
    }

    private struct LumenOpticsBars: View {
        private static let days: [CGFloat] = [0.3, 0.55, 0.2, 0.8, 0.45, 0.35, 0.95, 0.5, 0.25, 0.6, 0.4, 0.7]

        var body: some View {
            HStack(alignment: .bottom, spacing: 8) {
                ForEach(Self.days.indices, id: \.self) { index in
                    RoundedRectangle(cornerRadius: Lumen.barRadius, style: .continuous)
                        .fill(.tint.opacity(index == 6 ? 1 : 0.35))
                        .frame(height: 96 * Self.days[index])
                        .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 96, alignment: .bottom)
            .accessibilityHidden(true)
        }
    }
#endif
