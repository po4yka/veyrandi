#if os(iOS) && DEBUG
    import SwiftUI

    private struct LumenLabHemHandOff: ViewModifier {
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.dynamicTypeSize) private var textSize

        private static let fade = 0.55
        private static let shrink = 0.06
        private static let blur = 6.0

        func body(content: Content) -> some View {
            let large = textSize.isAccessibilitySize
            let moves = !reduceMotion && !large
            content.scrollTransition(.interactive, axis: .vertical) { view, phase in
                let leaving = phase == .topLeading ? -phase.value : 0
                return
                    view
                    .opacity(large ? 1 : 1 - Self.fade * leaving)
                    .scaleEffect(moves ? 1 - Self.shrink * leaving : 1, anchor: .bottom)
                    .offset(y: moves ? LumenHeroMotion.handOff * leaving : 0)
                    .blur(radius: moves ? Self.blur * leaving : 0)
            }
        }
    }

    struct LumenLabCapitalPage: View {
        @State private var preset = LumenLabHemPreset(rawValue: LumenLabLaunch.state) ?? .growth
        @State private var range = LumenLabHemRange(rawValue: LumenLabLaunch.value("-lumen-lab-range") ?? "") ?? .all
        @State private var responses = LumenOpticsResponses(motion: nil)
        @State private var position = ScrollPosition()
        @Environment(\.self) private var environment
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.displayScale) private var displayScale
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.nativePalette) private var palette

        private static let scroll = LumenLabLaunch.value("-lumen-lab-scroll").flatMap(Double.init)
        private static let ring = LumenLabLaunch.value("-lumen-lab-ring").flatMap(Double.init)

        private static let groups: [(String, [(String, Double)])] = [
            ("Assets", [("Main account", 8400), ("Savings", 12200), ("Brokerage", 14000)]),
            ("Liabilities", [("Car loan", 4900), ("Credit card", 1600)]),
            ("Accounts", [("Cash", 320), ("Travel card", 150), ("Deposit", 5000), ("Pension", 9800)]),
        ]

        private static let loop: LumenLoop = {
            var loop = LumenLoop()
            loop.set(running: true, at: .now)
            return loop
        }()

        private func light(top: Double) -> LumenOpticsLight? {
            let recipe = LumenOpticsRecipe(
                mood: preset.mood.lumen, lines: false, day: .both, dark: colorScheme == .dark, tuning: [:],
                palette: palette, environment: environment)
            var light = recipe.light(
                place: LumenOpticsPlace(top: top), scale: displayScale, still: reduceMotion, paused: false)
            light.loop = Self.loop
            return light
        }

        var body: some View {
            GeometryReader { proxy in
                let light = light(top: proxy.safeAreaInsets.top)
                ZStack(alignment: .top) {
                    (light.map { Color($0.page) } ?? Lumen.page).ignoresSafeArea()
                    if let light {
                        LumenOpticsBackdrop(light: light)
                    } else {
                        LumenBackdrop(mood: preset.mood.lumen, animated: true)
                    }
                    ScrollView {
                        VStack(alignment: .leading, spacing: Lumen.cardGap) {
                            LumenLabHemLead(preset: preset, range: range)
                                .id(preset)
                                .modifier(LumenLabHemHandOff())
                            LumenLabHemRangeControl(count: preset.snapshots.count, range: $range)
                                .padding(.bottom, 8)
                            ForEach(Self.groups, id: \.0) { group in card(group.0, rows: group.1) }
                            states
                        }
                        .padding(.horizontal, Lumen.pageMargin)
                        .padding(.top, 16)
                        .padding(.bottom, 32)
                    }
                    .scrollPosition($position)
                    .onScrollGeometryChange(for: Double.self) { geometry in
                        geometry.contentOffset.y
                    } action: { _, offset in
                        responses.scrolled(to: offset, clock: Self.loop.time(at: .now))
                    }
                }
                .environment(\.lumenOpticsLight, light)
                .environment(\.lumenOpticsResponses, responses)
                .onAppear {
                    if let age = Self.ring {
                        responses.heldTouch = SIMD4(proxy.size.width / 2, proxy.safeAreaInsets.top + 260, age, 1)
                    }
                    if let offset = Self.scroll { position.scrollTo(y: offset) }
                }
            }
            .navigationTitle(Text(verbatim: "Capital"))
            .navigationBarTitleDisplayMode(.inline)
        }

        private func card(_ title: String, rows: [(String, Double)]) -> some View {
            VStack(alignment: .leading, spacing: 12) {
                Text(verbatim: title).font(.headline)
                ForEach(rows, id: \.0) { row in
                    HStack {
                        Text(verbatim: row.0)
                        Spacer()
                        Text(verbatim: preset == .hidden ? "••••" : LumenLabHemLead.amount(row.1))
                            .monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                    }
                }
            }
            .lumenOpticsCard()
        }

        private var states: some View {
            Picker(selection: $preset) {
                ForEach(LumenLabHemPreset.allCases, id: \.self) { Text(verbatim: $0.title).tag($0) }
            } label: {
                Text(verbatim: "State")
            }
            .accessibilityIdentifier("lumenLab.capital.state")
            .lumenOpticsCard()
        }
    }
#endif
