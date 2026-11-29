#if DEBUG
    #if os(iOS)
        public import SwiftUI
        import VeyrandiCore

        enum LumenLabCase: String, CaseIterable, Identifiable, Sendable {
            case reserve
            case spectrum
            case fan
            case hem
            case capital
            case dayLine
            case gem
            case goal
            case current
            case loops
            case aurora

            var id: String { rawValue }

            var title: String {
                switch self {
                case .reserve: "Planning: the reserve"
                case .spectrum: "Analytics: the spectrum"
                case .fan: "Analytics: the spectrum, target forms"
                case .hem: "Capital: the hem"
                case .capital: "Capital: the lead on the optics light"
                case .dayLine: "Transactions: the day line"
                case .gem: "Sentence chip: the gem"
                case .goal: "Goal moment: the film pass"
                case .current: "Overview: the current and its wave"
                case .loops: "Four loops on one page"
                case .aurora: "The light only"
                }
            }
        }

        enum LumenLabLaunch {
            static let key = "-lumen-lab"

            static func value(_ name: String) -> String? {
                let arguments = ProcessInfo.processInfo.arguments
                guard let index = arguments.firstIndex(of: name), index + 1 < arguments.count else { return nil }
                return arguments[index + 1]
            }

            static var opened: LumenLabCase? { value(key).flatMap(LumenLabCase.init) }
            static var state: String { value("-lumen-lab-state") ?? "" }
            static var measure: Double? { value("-lumen-lab-measure").flatMap(Double.init) }
            static var film: Double? { value("-lumen-lab-film").flatMap(Double.init) }
            static var band: Double { value("-lumen-lab-band").flatMap(Double.init) ?? LumenHeroBand.width }

            static var scheme: ColorScheme? {
                let arguments = ProcessInfo.processInfo.arguments
                if arguments.contains("-lumen-lab-dark") { return .dark }
                return arguments.contains("-lumen-lab-light") ? .light : nil
            }
            static var flows: Bool { !ProcessInfo.processInfo.arguments.contains("-lumen-lab-still") }
            static var wave: Bool { !ProcessInfo.processInfo.arguments.contains("-lumen-lab-no-wave") }

            static var tilt: (source: LumenLabTiltSource, fixed: Double) {
                guard let text = value("-lumen-lab-tilt") else { return (.off, 0) }
                if let source = LumenLabTiltSource(rawValue: text) { return (source, 0) }
                return (.still, Double(text) ?? 0)
            }
        }

        public struct LumenLabGallery: View {
            @State private var path: [LumenLabCase] = LumenLabLaunch.opened.map { [$0] } ?? []
            @State private var responses: LumenOpticsResponses

            public init(motion: (any LumenOpticsMotion)? = nil) {
                _responses = State(initialValue: LumenOpticsResponses(motion: motion))
            }

            public var body: some View {
                NavigationStack(path: $path) {
                    List(LumenLabCase.allCases) { item in
                        NavigationLink(value: item) { Text(verbatim: item.title) }
                            .accessibilityIdentifier("lumenLab.case.\(item.rawValue)")
                    }
                    .navigationTitle(Text(verbatim: "Lumen lab"))
                    .navigationDestination(for: LumenLabCase.self) { item in
                        if item == .capital {
                            LumenLabCapitalPage()
                        } else {
                            LumenLabPage(item: item, responses: responses)
                        }
                    }
                }
                .preferredColorScheme(LumenLabLaunch.scheme)
            }
        }

        private struct LumenLabTiltProvider<Content: View>: View {
            let source: LumenLabTiltSource
            let fixed: Double
            let responses: LumenOpticsResponses
            @ViewBuilder let content: Content

            static func held(_ tilt: Double) -> SIMD2<Double> {
                SIMD2(tilt * LumenOpticsResponses.limit, .leastNonzeroMagnitude)
            }

            var body: some View {
                switch source {
                case .off: content.environment(\.lumenLabTilt, nil)
                case .still:
                    content.environment(\.lumenLabTilt, fixed).environment(\.lumenOpticsResponses, responses)
                case .sweep, .device:
                    TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
                        content.environment(\.lumenLabTilt, tilt(at: timeline.date))
                            .environment(\.lumenOpticsResponses, responses)
                    }
                }
            }

            private func tilt(at date: Date) -> Double {
                guard source == .sweep else {
                    return min(max(responses.moment(at: date).tilt.x / LumenOpticsResponses.limit, -1), 1)
                }
                let tilt = sin(date.timeIntervalSinceReferenceDate * 0.9)
                responses.hold(Self.held(tilt))
                return tilt
            }
        }

        struct LumenLabPage: View {
            let item: LumenLabCase
            let responses: LumenOpticsResponses
            @State private var reserve = LumenLabReservePreset(rawValue: LumenLabLaunch.state) ?? .under
            @State private var hem = LumenLabHemPreset(rawValue: LumenLabLaunch.state) ?? .growth
            @State private var day = LumenLabDayPreset(rawValue: LumenLabLaunch.state) ?? .usual
            @State private var hidden = LumenLabLaunch.state == "hidden"
            @State private var source = LumenLabLaunch.tilt.source
            @State private var fixed = LumenLabLaunch.tilt.fixed
            @State private var flows = LumenLabLaunch.flows
            @State private var wave = LumenLabLaunch.wave
            @State private var band = LumenLabLaunch.band
            @State private var meter = LumenLabMeter()

            private var mood: LumenMood {
                switch item {
                case .reserve: reserve.mood.lumen
                case .hem: hem.mood.lumen
                case .dayLine: hidden ? .neutral : day.days.mood.lumen
                case .current, .loops, .goal: .surplus
                default: .neutral
                }
            }

            private var run: String {
                [
                    item.rawValue, item == .reserve ? reserve.rawValue : item == .hem ? hem.rawValue : "",
                    source.rawValue,
                ]
                .filter { !$0.isEmpty }.joined(separator: "-") + (flows ? "" : "-still")
            }

            var body: some View {
                ZStack(alignment: .top) {
                    Lumen.page.ignoresSafeArea()
                    LumenBackdrop(mood: mood, animated: flows)
                    LumenLabTiltProvider(source: source, fixed: fixed, responses: responses) {
                        ScrollView {
                            VStack(alignment: .leading, spacing: 24) {
                                LumenLabContent(
                                    item: item, reserve: reserve, hem: hem, day: day, hidden: hidden, wave: wave)
                                controls
                            }
                            .padding(.horizontal, Lumen.pageMargin)
                            .padding(.top, 16)
                        }
                    }
                }
                .environment(\.lumenLabFlows, flows)
                .environment(\.lumenLabBandWidth, band)
                .navigationTitle(Text(verbatim: item.title))
                .navigationBarTitleDisplayMode(.inline)
                .onChange(of: [source.rawValue, String(fixed)], initial: true) {
                    switch source {
                    case .device:
                        responses.stop()
                        responses.start()
                    case .still: responses.hold(LumenLabTiltProvider<EmptyView>.held(fixed))
                    case .off, .sweep: responses.stop()
                    }
                }
                .onDisappear { responses.stop() }
                .task {
                    guard let seconds = LumenLabLaunch.measure else { return }
                    try? await Task.sleep(for: .seconds(3))
                    meter.start(name: run, seconds: seconds)
                }
            }

            private var controls: some View {
                VStack(alignment: .leading, spacing: 12) {
                    states
                    Picker(selection: $source) {
                        ForEach(LumenLabTiltSource.allCases, id: \.self) { Text(verbatim: $0.rawValue).tag($0) }
                    } label: {
                        Text(verbatim: "Tilt")
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("lumenLab.tilt")
                    if source == .still {
                        Slider(value: $fixed, in: -1...1) { Text(verbatim: "Tilt value") }
                    }
                    if source != .off {
                        Slider(value: $band, in: 0.04...0.2) { Text(verbatim: "Band width") }
                        Text(verbatim: "Band width \(Int((band * 100).rounded())) % of the bundle")
                            .font(.footnote).foregroundStyle(Lumen.secondaryInk)
                    }
                    Toggle(isOn: $flows) { Text(verbatim: "Loops") }
                    Button {
                        meter.start(name: run, seconds: 10)
                    } label: {
                        Text(verbatim: meter.running ? "Measuring…" : "Measure 10 s")
                    }
                    .buttonStyle(.bordered)
                    .disabled(meter.running)
                    if let result = meter.result {
                        Text(verbatim: LumenLabContent.text(result))
                            .font(.footnote).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                            .accessibilityIdentifier("lumenLab.result")
                    }
                }
                .lumenCard()
            }

            @ViewBuilder private var states: some View {
                switch item {
                case .reserve:
                    Picker(selection: $reserve) {
                        ForEach(LumenLabReservePreset.allCases, id: \.self) { Text(verbatim: $0.title).tag($0) }
                    } label: {
                        Text(verbatim: "State")
                    }
                case .hem:
                    Picker(selection: $hem) {
                        ForEach(LumenLabHemPreset.allCases, id: \.self) { Text(verbatim: $0.title).tag($0) }
                    } label: {
                        Text(verbatim: "State")
                    }
                case .dayLine:
                    Picker(selection: $day) {
                        ForEach(LumenLabDayPreset.allCases, id: \.self) { Text(verbatim: $0.title).tag($0) }
                    } label: {
                        Text(verbatim: "State")
                    }
                    Toggle(isOn: $hidden) { Text(verbatim: "Hidden amounts") }
                case .spectrum:
                    Toggle(isOn: $hidden) { Text(verbatim: "Hidden amounts") }
                case .current:
                    Toggle(isOn: $wave) { Text(verbatim: "Slow wave of the threads") }
                default:
                    EmptyView()
                }
            }
        }

        struct LumenLabContent: View {
            let item: LumenLabCase
            let reserve: LumenLabReservePreset
            let hem: LumenLabHemPreset
            var day = LumenLabDayPreset.usual
            let hidden: Bool
            let wave: Bool
            @Environment(\.nativePalette) private var palette
            @Environment(\.lumenLabTilt) private var tilt

            private var spent: [LumenHeroPart] {
                LumenLabSpectrumGroup.sample(palette).map { LumenHeroPart(fraction: $0.amount, color: $0.color) }
            }

            var body: some View {
                switch item {
                case .reserve: LumenLabReserveHero(preset: reserve)
                case .spectrum: LumenLabSpectrumHero(hidden: hidden)
                case .fan: LumenLabFanHero()
                case .hem: LumenLabHemHero(preset: hem)
                case .capital: EmptyView()
                case .dayLine: LumenLabDayLineHero(preset: day, hidden: hidden)
                case .gem:
                    VStack(alignment: .leading, spacing: 28) {
                        LumenLabChipPage(light: light)
                        gems
                    }
                case .goal: LumenLabGoalLab()
                case .current: LumenHeroCurrent(lit: 14, mood: .surplus, pace: 0.6, spent: spent, wave: wave, refill: 0)
                case .loops: loops
                case .aurora: Color.clear.frame(height: 320)
                }
            }

            private var loops: some View {
                VStack(alignment: .leading, spacing: 24) {
                    LumenHeroCurrent(lit: 14, mood: .surplus, pace: 0.6, spent: spent, refill: 0)
                    LumenLabReserveMark(plan: LumenLabReservePlan(reserve: LumenLabReservePreset.under.reserve))
                    LumenLabSpectrumMark(plan: LumenLabSpectrumPlan(groups: LumenLabSpectrumGroup.sample(palette)))
                    LumenLabHemCurtain(plan: LumenLabHemPlan(snapshots: LumenLabHemPreset.growth.snapshots))
                }
            }

            private var light: CGVector {
                let turn = (15 + 20 * (tilt ?? 0)) * Double.pi / 180
                return CGVector(dx: sin(turn), dy: cos(turn))
            }

            private var gems: some View {
                let chip = SummaryChip(
                    kind: .category(EntityID(), color: OverviewColors.category(CategoryColor.housing)), name: "Housing",
                    glyph: "house")
                let lead = "You spent an estimated 1.430,97 €. The largest share went to"
                let treatments: [(SummaryChipTreatment, String, Double)] = [
                    (.sticker, "Sticker (today)", 1), (.gem, "Gem, caustic at the value of today", 1),
                    (.gem, "Gem, caustic at twice the value of today", 2),
                    (.gem, "Gem, caustic at three times the value of today", 3), (.flat, "Flat", 1),
                ]
                return VStack(alignment: .leading, spacing: 28) {
                    ForEach(treatments, id: \.1) { treatment, name, boost in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(verbatim: name).font(.caption).foregroundStyle(Lumen.secondaryInk)
                            SummarySentence(chip: chip, trailing: " 752,50 €.") { chip in
                                Text("\(Text(verbatim: lead)) \(chip) \(Text(verbatim: "752,50 €."))")
                            }
                            .environment(\.summaryChipTreatment, treatment)
                            .environment(\.lumenGemBoost, boost)
                        }
                    }
                }
                .environment(\.lumenLight, light)
            }

            static func text(_ result: LumenLabMeasurement) -> String {
                let rate = result.rate.formatted(.number.precision(.fractionLength(1)))
                let refresh = result.refresh.formatted(.number.precision(.fractionLength(0)))
                let late = result.p95Milliseconds.formatted(.number.precision(.fractionLength(1)))
                let cpu = (result.cpuShare * 100).formatted(.number.precision(.fractionLength(0)))
                return "\(rate) frames each second at \(refresh) Hz · p95 \(late) ms · \(result.hitches) late frames"
                    + " · CPU \(cpu) % · thermal \(result.thermalStart) to \(result.thermalEnd)"
            }
        }
    #endif
#endif
