#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct LumenOpticsLook: Equatable, Sendable {
        var edge: Double
        var decay: Double
        var strength: Double
        var rays: Double
        var glow = 1.0
        var haze = 0.35
        var level: Double
        var grain: Double
        var even = 0.6
        var bevel = 11.0
        var thickness = 14.0
        var index = 1.5
        var gain = 0.5
        var frost = 0.15
        var rim: Double
        var hairline: Double
        var guide: Double
        var guideLength: Double
        var white: Double
        var gloss = 1.5

        static func look(dark: Bool, tuning: [String: Double]) -> LumenOpticsLook {
            var look = LumenOpticsLook(
                edge: 0.08, decay: 3, strength: strength(dark: dark), rays: rays(dark: dark),
                level: dark ? 0.45 : 0.42, grain: dark ? 0.9 : 0.4, rim: dark ? 0.55 : 0.8,
                hairline: dark ? 0.08 : 0.1, guide: dark ? 4 : 6, guideLength: dark ? 150 : 200,
                white: dark ? 0 : 0.35)
            look.edge = tuning["edge"] ?? look.edge
            look.decay = tuning["decay"] ?? look.decay
            look.rays = tuning["rays"] ?? look.rays
            look.strength = tuning["strength"] ?? look.strength
            look.glow = tuning["glow"] ?? glow(dark: dark)
            look.haze = tuning["haze"] ?? look.haze
            look.level = tuning["level"] ?? look.level
            look.grain = tuning["grain"] ?? look.grain
            look.even = tuning["even"] ?? look.even
            return look
        }

        static func strength(dark: Bool) -> Double { dark ? 1 : 5 }
        static func rays(dark: Bool) -> Double { dark ? 0.8 : 0.5 }
        static func glow(dark: Bool) -> Double { dark ? 3 : 1 }
    }

    enum LumenOpticsDay: Int, CaseIterable, Identifiable, Sendable {
        case clean
        case paper
        case bright
        case both

        var id: Int { rawValue }

        var title: String {
            switch self {
            case .clean: "Clean"
            case .paper: "Paper"
            case .bright: "Bright"
            case .both: "Both"
            }
        }

        var hasPaper: Bool { self == .paper || self == .both }
        var isBright: Bool { self == .bright || self == .both }
    }

    enum LumenOpticsPalette {
        static func lines(_ mood: LumenMood, dark: Bool) -> [UInt32]? {
            switch (mood, dark) {
            case (.surplus, false): [0x7FE3A8, 0x74DCC0, 0xC9BCFF]
            case (.surplus, true): [0x2ADF7C, 0x18C9A0, 0x6B4BFF]
            case (.deficit, false): [0xFF9C8F, 0xF58FA8, 0xFFC27A]
            case (.deficit, true): [0xFF4D3D, 0xE0355A, 0xFF9F1C]
            case (.neutral, _), (.life, _): nil
            }
        }

        static func resolved(_ hex: UInt32, opacity: Double) -> Color.Resolved {
            Color.Resolved(
                red: Float((hex >> 16) & 0xFF) / 255, green: Float((hex >> 8) & 0xFF) / 255,
                blue: Float(hex & 0xFF) / 255, opacity: Float(opacity))
        }
    }

    struct LumenOpticsLight: Equatable, Sendable {
        var look: LumenOpticsLook
        var mood: LumenMood
        var stops: [Color.Resolved]
        var page: Color.Resolved
        var card: Color.Resolved
        var place: LumenOpticsPlace
        var veil: Double
        var textLimit: Double
        var scale: Double
        var still: Bool
        var paused: Bool
        var edgeShare = 0.4
        var bright: Color?
        var brightIsLight = true
        var loop = LumenLoop()
        var presented = false

        static let reach = 420.0
        static let lowest = 1.2
        static let sheen = 0.35
        static let plainLine = 0.3
        static let parallax = 16.0
        static let margin = 0.95
        static let shineHeight = 96.0
        static let noBottom = 4000.0
        static let radius = Double(Lumen.cardRadius)
        private static let seed: (x: Double, y: Double) = {
            #if DEBUG
                if let fixed = LumenLaunchArgument.double("light-optics-seed") { return (fixed, fixed * 0.37) }
            #endif
            return (Double.random(in: 0...64), Double.random(in: 0...64))
        }()

        var stopped: Bool { still || paused }

        @MainActor
        func profile(at date: Date, from responses: LumenOpticsResponses?) -> [Float] {
            let rate = LumenOpticsProfile.rate
            let query = LumenOpticsProfile.Query(
                time: (Float(time(at: date)) * rate).rounded(.down) / rate, seed: Float(Self.seed.x),
                offset: Float(Self.seed.y))
            return responses?.profile(query) ?? LumenOpticsProfile.values(query)
        }

        func page(at date: Date, moment: LumenOpticsMoment, profile: [Float]) -> [Shader.Argument] {
            arguments(at: date, profile: profile) + moves(moment)
        }

        func pane(frame: CGRect, at date: Date, moment: LumenOpticsMoment, profile: [Float]) -> [Shader.Argument] {
            let place: [Shader.Argument] = [
                .float4(frame.minX + place.inset.x, frame.minY + place.inset.y, frame.width, frame.height)
            ]
            let glass: [Shader.Argument] = [
                Self.float4(page), Self.float4(card),
                .float4(Self.radius, look.bevel, look.thickness, look.index),
                .float4(veil, look.gain, look.frost, textLimit),
                .float4(Self.sheen, Self.plainLine, look.rim, look.hairline),
                .float4(look.guide, look.guideLength, look.white, edgeShare),
            ]
            return place + arguments(at: date, profile: profile) + glass + moves(moment)
        }

        func shine(frame: CGRect, at date: Date, moment: LumenOpticsMoment, profile: [Float]) -> [Shader.Argument] {
            let place: [Shader.Argument] = [
                .float4(frame.minX + place.inset.x, frame.minY + place.inset.y, frame.width, Self.noBottom)
            ]
            let glass: [Shader.Argument] = [
                .float4(Self.radius, look.bevel, look.thickness, look.index),
                .float4(Self.sheen, Self.plainLine, look.rim, Self.shineHeight),
            ]
            return place + arguments(at: date, profile: profile) + glass + moves(moment)
        }

        private func time(at date: Date) -> Double {
            still ? 0 : loop.time(at: date)
        }

        private func arguments(at date: Date, profile: [Float]) -> [Shader.Argument] {
            let light: [Shader.Argument] = [
                .float4(time(at: date), Self.seed.x, Self.seed.y, scale),
                .float4(place.top, Self.reach, look.edge, look.decay),
                .float3(look.strength, look.rays, look.glow),
                .float4(look.haze, look.level, look.grain, look.even),
            ]
            let table: [Shader.Argument] = [
                .floatArray(profile), .float2(LumenOpticsProfile.origin, LumenOpticsProfile.step),
            ]
            return light + stops.map(Self.float4) + table
        }

        private func moves(_ moment: LumenOpticsMoment) -> [Shader.Argument] {
            [
                .float4(moment.tilt.x, moment.tilt.y, Self.parallax, look.gloss),
                .float4(moment.touch.x, moment.touch.y, moment.touch.z, moment.touch.w),
            ]
        }

        private static func float4(_ color: Color.Resolved) -> Shader.Argument {
            .float4(
                color.red * color.opacity, color.green * color.opacity, color.blue * color.opacity, color.opacity)
        }

        static func textLimit(
            stops: [Color.Resolved], page: Color.Resolved, card: Color.Resolved, veil: Double, inks: [Color.Resolved]
        ) -> Double {
            let middle = plain(page) * (1 - veil) + plain(card) * veil
            var tints = stops.map(plain)
            for first in stops.indices {
                for second in stops.indices where second > first {
                    for part in [0.25, 0.5, 0.75] {
                        tints.append(plain(stops[first]) * part + plain(stops[second]) * (1 - part))
                    }
                }
            }
            return margin * LumenOpticsContrast.limit(inks: inks.map(ink), tints: tints, grounds: [middle])
        }

        static func pageLimit(
            _ color: Color.Resolved, page: Color.Resolved, card: Color.Resolved, veil: Double, inks: [Color.Resolved]
        ) -> Double {
            margin
                * LumenOpticsContrast.limit(
                    inks: inks.map(ink), tints: [plain(color)], grounds: [plain(page)], veil: (plain(card), veil))
        }

        private static func plain(_ color: Color.Resolved) -> SIMD3<Double> {
            SIMD3(Double(color.red), Double(color.green), Double(color.blue))
        }

        private static func ink(_ color: Color.Resolved) -> SIMD4<Double> {
            SIMD4(Double(color.red), Double(color.green), Double(color.blue), Double(color.opacity))
        }
    }

    extension EnvironmentValues {
        @Entry var lumenOpticsLight: LumenOpticsLight?
        @Entry var lumenOpticsResponses: LumenOpticsResponses?
    }

    struct LumenOpticsBackdrop: View {
        let light: LumenOpticsLight
        @Environment(\.lumenOpticsResponses) private var responses

        var body: some View {
            tint(NativeShaderLibrary.library.lumenOpticsPage, zoom: 2)
            if let bright = light.bright {
                Rectangle().fill(bright)
                    .mask { tint(NativeShaderLibrary.library.lumenOpticsCore, zoom: 3) }
                    .frame(height: light.place.top + LumenOpticsLight.lowest * LumenOpticsLight.reach)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
            }
        }

        private func tint(_ function: ShaderFunction, zoom: Double) -> some View {
            GeometryReader { proxy in
                LumenClockView(paused: light.stopped) { date in
                    layer(function, zoom: zoom, size: proxy.size, at: date)
                }
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }

        private func layer(_ function: ShaderFunction, zoom: Double, size: CGSize, at date: Date) -> some View {
            let moment = responses?.moment(at: date) ?? LumenOpticsMoment()
            let profile = light.profile(at: date, from: responses)
            let arguments = light.page(at: date, moment: moment, profile: profile) + [.float(zoom)]
            return Rectangle().fill(.white)
                .frame(width: size.width / zoom, height: size.height / zoom)
                .colorEffect(Shader(function: function, arguments: arguments))
                .drawingGroup()
                .scaleEffect(zoom, anchor: .topLeading)
                .frame(width: size.width, height: size.height, alignment: .topLeading)
        }
    }

    private struct LumenOpticsPane: View {
        let light: LumenOpticsLight
        var shine = false
        @Environment(\.lumenOpticsResponses) private var responses
        @State private var near = true

        var body: some View {
            let library = NativeShaderLibrary.library
            let function = shine ? library.lumenOpticsShine : library.lumenOpticsPane
            LumenClockView(paused: light.stopped || !near) { date in
                let moment = responses?.moment(at: date) ?? LumenOpticsMoment()
                let profile = light.profile(at: date, from: responses)
                Rectangle().fill(.white)
                    .visualEffect { [light, shine] view, proxy in
                        let shown = LumenOpticsReach.draws(proxy.size, in: proxy.bounds(of: .scrollView))
                        var arguments: [Shader.Argument] = []
                        if shown {
                            let frame = proxy.frame(in: .global)
                            arguments =
                                shine
                                ? light.shine(frame: frame, at: date, moment: moment, profile: profile)
                                : light.pane(frame: frame, at: date, moment: moment, profile: profile)
                        }
                        return view.colorEffect(Shader(function: function, arguments: arguments), isEnabled: shown)
                            .opacity(shown ? 1 : 0)
                    }
            }
            .onGeometryChange(for: Bool.self) { proxy in
                LumenOpticsReach.draws(proxy.size, in: proxy.bounds(of: .scrollView), margin: LumenOpticsReach.lead)
            } action: { value in
                near = value
            }
            .accessibilityHidden(true)
        }
    }

    struct LumenOpticsSurface: View {
        let light: LumenOpticsLight
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            ZStack {
                ZStack(alignment: .top) {
                    LumenOpticsPane(light: light)
                    if let bright = light.bright {
                        Rectangle().fill(bright).mask { LumenOpticsPane(light: light, shine: true) }
                            .frame(maxHeight: LumenOpticsLight.shineHeight)
                            .frame(maxHeight: .infinity, alignment: .top)
                            .allowedDynamicRange(.constrainedHigh)
                    }
                }
                .id(light.mood)
                .transition(.opacity)
            }
            .animation(hidden ? nil : reduceMotion ? Motion.fade : Motion.lumen, value: light.mood)
        }
    }

    #if DEBUG
        private struct LumenOpticsCardModifier: ViewModifier {
            var padding: CGFloat
            @Environment(\.lumenOpticsLight) private var light
            @Environment(\.lumenOpticsResponses) private var responses
            @Environment(\.colorSchemeContrast) private var contrast
            @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
            @GestureState private var press: CGPoint?

            func body(content: Content) -> some View {
                if let light, contrast != .increased, !reduceTransparency {
                    content
                        .padding(padding)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                        .background { LumenOpticsSurface(light: light) }
                        .contentShape(.rect(cornerRadius: Lumen.cardRadius))
                        .simultaneousGesture(
                            DragGesture(minimumDistance: 0, coordinateSpace: .global)
                                .updating($press) { value, state, _ in state = state ?? value.startLocation }
                        )
                        .onChange(of: press) { old, new in
                            guard old == nil, let new else { return }
                            responses?.touched(at: SIMD2(new.x + light.place.inset.x, new.y + light.place.inset.y))
                        }
                        .nativeResultHaptic(.impact(flexibility: .soft, intensity: 0.5), when: press != nil)
                } else {
                    content.lumenCard(padding: padding)
                }
            }
        }

        extension View {
            func lumenOpticsCard(padding: CGFloat = Lumen.cardPadding) -> some View {
                modifier(LumenOpticsCardModifier(padding: padding))
            }
        }
    #endif
#endif
