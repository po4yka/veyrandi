#if os(iOS) && DEBUG
    import SwiftUI

    enum LumenOpticsVariant: Int, CaseIterable, Identifiable, Sendable {
        case today
        case rays
        case curtain

        var id: Int { rawValue }

        var title: String {
            switch self {
            case .today: "Today"
            case .rays: "Rays"
            case .curtain: "Curtain"
            }
        }
    }

    struct LumenOpticsLook: Equatable, Sendable {
        var edge: Double
        var decay: Double
        var strength: Double
        var bevel: Double
        var thickness: Double
        var index: Double
        var gain: Double
        var frost: Double
        var dispersion: Double
        var rim: Double
        var hairline: Double
        var guide: Double
        var guideLength: Double
        var pool: Double
        var gloss: Double

        static func look(_ variant: LumenOpticsVariant, dark: Bool) -> LumenOpticsLook? {
            switch variant {
            case .today: nil
            case .rays:
                LumenOpticsLook(
                    edge: 0.35, decay: 0.3, strength: dark ? 0.9 : 1, bevel: 11, thickness: 14, index: 1.5,
                    gain: 2, frost: 0.15, dispersion: 0.08, rim: 0.8, hairline: dark ? 0.16 : 0.1,
                    guide: 4, guideLength: 150, pool: 0.6, gloss: 1.5)
            case .curtain:
                LumenOpticsLook(
                    edge: 0.15, decay: 1.4, strength: 1, bevel: 11, thickness: 14, index: 1.5,
                    gain: 2, frost: 0.15, dispersion: 0.08, rim: 0.8, hairline: dark ? 0.16 : 0.1,
                    guide: 4, guideLength: 150, pool: 0.6, gloss: 1.5)
            }
        }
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
        var stops: [Color.Resolved]
        var page: Color.Resolved
        var card: Color.Resolved
        var top: Double
        var veil: Double
        var scale: Double
        var still: Bool

        static let reach = 420.0
        static let frame = 1.0 / 30.0
        static let spill = 12.0
        static let sheen = 0.35
        static let plainLine = 0.3
        static let parallax = 6.0
        private static let epoch = Date()
        private static let seed: (x: Double, y: Double) = {
            guard let fixed = UserDefaults.standard.string(forKey: "light-optics-seed").flatMap(Double.init) else {
                return (Double.random(in: 0...64), Double.random(in: 0...64))
            }
            return (fixed, fixed * 0.37)
        }()

        func page(at date: Date, tilt: SIMD2<Double>) -> [Shader.Argument] {
            arguments(at: date) + [.float4(tilt.x, tilt.y, Self.parallax, 0)]
        }

        private func arguments(at date: Date) -> [Shader.Argument] {
            let time = still ? 0 : date.timeIntervalSince(Self.epoch)
            let light: [Shader.Argument] = [
                .float4(time, Self.seed.x, Self.seed.y, scale),
                .float4(top, Self.reach, look.edge, look.decay),
                .float(look.strength),
            ]
            return light + stops.map(Self.float4)
        }

        func pane(frame: CGRect, radius: Double, at date: Date, tilt: SIMD2<Double>) -> [Shader.Argument] {
            let place: [Shader.Argument] = [.float4(frame.minX, frame.minY, frame.width, frame.height)]
            let glass: [Shader.Argument] = [
                Self.float4(page), Self.float4(card),
                .float4(radius, look.bevel, look.thickness, look.index),
                .float4(veil, look.gain, look.frost, look.dispersion),
                .float4(Self.sheen, Self.plainLine, look.rim, look.hairline),
                .float4(look.guide, look.guideLength, look.pool, Self.spill),
                .float4(tilt.x, tilt.y, Self.parallax, look.gloss),
            ]
            return place + arguments(at: date) + glass
        }

        private static func float4(_ color: Color.Resolved) -> Shader.Argument {
            .float4(
                color.red * color.opacity, color.green * color.opacity, color.blue * color.opacity, color.opacity)
        }
    }

    extension EnvironmentValues {
        @Entry var lumenOpticsLight: LumenOpticsLight?
        @Entry var lumenOpticsTilt: LumenOpticsTilt?
    }

    struct LumenOpticsBackdrop: View {
        let light: LumenOpticsLight
        @Environment(\.lumenOpticsTilt) private var tilt

        var body: some View {
            let function = NativeShaderLibrary.library.lumenOpticsPage
            TimelineView(.animation(minimumInterval: LumenOpticsLight.frame, paused: light.still)) { context in
                let arguments = light.page(at: context.date, tilt: tilt?.value ?? .zero)
                Rectangle().fill(.white).colorEffect(Shader(function: function, arguments: arguments))
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }

    private struct LumenOpticsPane: View {
        let light: LumenOpticsLight
        @Environment(\.lumenOpticsTilt) private var tilt

        var body: some View {
            let function = NativeShaderLibrary.library.lumenOpticsPane
            let radius = Double(Lumen.cardRadius)
            TimelineView(.animation(minimumInterval: LumenOpticsLight.frame, paused: light.still)) { context in
                let date = context.date
                let lean = tilt?.value ?? .zero
                Rectangle().fill(.white)
                    .padding(.bottom, -LumenOpticsLight.spill)
                    .visualEffect { [light] view, proxy in
                        view.colorEffect(
                            Shader(
                                function: function,
                                arguments: light.pane(
                                    frame: proxy.frame(in: .global), radius: radius, at: date, tilt: lean)))
                    }
            }
            .accessibilityHidden(true)
        }
    }

    private struct LumenOpticsCardModifier: ViewModifier {
        var padding: CGFloat
        @Environment(\.lumenOpticsLight) private var light
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

        func body(content: Content) -> some View {
            if let light, contrast != .increased, !reduceTransparency {
                content
                    .padding(padding)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .background { LumenOpticsPane(light: light) }
                    .contentShape(.rect(cornerRadius: Lumen.cardRadius))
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
