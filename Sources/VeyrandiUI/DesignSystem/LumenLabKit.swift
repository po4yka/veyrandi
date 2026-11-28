#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication

    extension EnvironmentValues {
        @Entry var lumenLabTilt: Double?
        @Entry var lumenLabFlows = true
        @Entry var lumenLabBandWidth = LumenLabBand.width
    }

    extension LumenLabMood {
        var lumen: LumenMood {
            switch self {
            case .surplus: .surplus
            case .neutral: .neutral
            case .deficit: .deficit
            }
        }
    }

    struct LumenLabFrame: Sendable {
        let ink: Color
        let neutral: Color
        let tint: Color
        let positive: Color
        let negative: Color
        let dark: Bool
        let plain: Bool
        let line: CGFloat
        let time: Double?
        let tilt: Double?
        var bandWidth = LumenLabBand.width

        var weight: CGFloat { line + (plain ? 0.6 : 0) }
        var guide: Color { ink.opacity(NativeChartStyle.guideOpacity) }

        func strength(_ base: Double, at place: Double) -> Double {
            guard let tilt, !plain else { return base }
            let gain = LumenLabBand.gain(at: place, tilt: tilt, width: bandWidth)
            return LumenLabBand.strength(base, gain: gain, dark: dark)
        }

        func shading(_ color: Color, base: Double, width: CGFloat) -> GraphicsContext.Shading {
            guard tilt != nil, !plain, width > 0 else { return .color(color.opacity(base)) }
            let stops = (0...32).map { step -> Gradient.Stop in
                let place = Double(step) / 32
                return .init(color: color.opacity(strength(base, at: place)), location: place)
            }
            return .linearGradient(Gradient(stops: stops), startPoint: .zero, endPoint: CGPoint(x: width, y: 0))
        }

        func stroke(
            _ path: Path, _ color: Color, base: Double, width: CGFloat, in context: inout GraphicsContext
        ) {
            context.stroke(
                path, with: shading(color, base: base, width: width),
                style: StrokeStyle(lineWidth: weight, lineCap: plain ? .butt : .round, lineJoin: .round))
        }

        func hairline(_ path: Path, in context: inout GraphicsContext, dash: [CGFloat] = []) {
            context.stroke(path, with: .color(guide), style: StrokeStyle(lineWidth: plain ? 2 : 1, dash: dash))
        }

        func head(at point: CGPoint, color: Color, in context: inout GraphicsContext) {
            let side = weight * 2.6
            let dot = Path(ellipseIn: CGRect(x: point.x - side / 2, y: point.y - side / 2, width: side, height: side))
            if dark, !plain {
                var glow = context
                glow.addFilter(.shadow(color: color.opacity(0.7), radius: side))
                glow.fill(dot, with: .color(color))
            } else {
                context.fill(dot, with: .color(color))
            }
        }

        func turn(seed: Double, speed: Double) -> Double? {
            guard let time else { return nil }
            return (time * speed * (0.12 + 0.06 * seed) + seed * 7).truncatingRemainder(dividingBy: 1)
        }

        func run(
            _ part: (CGFloat, CGFloat) -> Path, along span: ClosedRange<CGFloat>, turn: Double, color: Color,
            in context: inout GraphicsContext
        ) {
            let length = span.upperBound - span.lowerBound
            let front = span.lowerBound + (CGFloat(turn) * 1.3 - 0.1) * length
            let tail = front - 0.22 * length
            let (start, end) = (max(span.lowerBound, tail), min(span.upperBound, front))
            guard end - start > 3 else { return }
            let rise = min(max(turn / 0.14, 0), 1)
            let shade = (dark ? Color.white : color).opacity((dark ? 0.6 : 0.8) * rise)
            let light = Gradient(stops: [
                .init(color: shade.opacity(0), location: 0), .init(color: shade, location: 0.8),
                .init(color: shade.opacity(0), location: 1),
            ])
            context.stroke(
                part(start, end),
                with: .linearGradient(light, startPoint: CGPoint(x: tail, y: 0), endPoint: CGPoint(x: front, y: 0)),
                style: StrokeStyle(lineWidth: weight + 0.7, lineCap: .butt, lineJoin: .round))
        }

        static func seed(_ index: Int) -> Double {
            Double((index * 37) % LumenLabThread.count) / Double(LumenLabThread.count)
        }
    }

    struct LumenLabClock<Content: View>: View {
        @ViewBuilder let content: (Double?) -> Content
        @State private var origin = Date()
        @State private var visible = true
        @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        @State private var hot = LumenLabClock.isHot
        @Environment(\.lumenLabFlows) private var flows
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.scenePhase) private var scenePhase

        private static var isHot: Bool {
            let state = ProcessInfo.processInfo.thermalState
            return state == .serious || state == .critical
        }

        var body: some View {
            let moves = flows && !reduceMotion
            let runs = moves && visible && scenePhase == .active && !lowPower && !hot
            TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !runs)) { timeline in
                content(moves ? timeline.date.timeIntervalSince(origin) : nil)
            }
            .onScrollVisibilityChange(threshold: 0.05) { visible = $0 }
            .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
                Task { @MainActor in lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled }
            }
            .onReceive(NotificationCenter.default.publisher(for: ProcessInfo.thermalStateDidChangeNotification)) { _ in
                Task { @MainActor in hot = Self.isHot }
            }
        }
    }

    struct LumenLabMark<Model: Sendable>: View {
        let model: Model
        let height: CGFloat
        let draw: @Sendable (Model, LumenLabFrame, inout GraphicsContext, CGSize) -> Void
        @Environment(\.lumenLabTilt) private var tilt
        @Environment(\.lumenLabBandWidth) private var bandWidth
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.layoutDirection) private var direction
        @Environment(\.nativePalette) private var palette
        @ScaledMetric(relativeTo: .body) private var line: CGFloat = 1.4

        var body: some View {
            let colors = OverviewColors(palette: palette)
            LumenLabClock { time in
                let frame = LumenLabFrame(
                    ink: colors.ink, neutral: colors.neutral, tint: Lumen.tint(palette), positive: Lumen.income,
                    negative: Lumen.overspend, dark: colorScheme == .dark, plain: contrast == .increased, line: line,
                    time: time, tilt: reduceMotion ? nil : tilt, bandWidth: bandWidth)
                Canvas(rendersAsynchronously: true) { @Sendable [model, draw] context, size in
                    guard size.width > 0 else { return }
                    draw(model, frame, &context, size)
                }
            }
            .frame(height: height)
            .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
            .accessibilityHidden(true)
        }
    }

    struct LumenLabScrub: ViewModifier {
        let steps: Int
        var holds = false
        @Binding var selection: Int?
        @State private var extent: CGFloat = 0
        @Environment(\.layoutDirection) private var direction

        func body(content: Content) -> some View {
            content
                .contentShape(.rect)
                .onGeometryChange(for: CGFloat.self) {
                    $0.size.width
                } action: {
                    extent = $0
                }
                .gesture(SpatialTapGesture().onEnded { selection = index(at: $0.location.x) })
                .gesture(
                    DragGesture(minimumDistance: 12)
                        .onChanged { selection = index(at: $0.location.x) }
                        .onEnded { _ in if !holds { selection = nil } }
                )
                .nativeScrubHaptic(selection)
        }

        private func index(at offset: CGFloat) -> Int? {
            guard steps >= 1, extent > 0 else { return nil }
            let part = min(max(offset / extent, 0), 1)
            let place = direction == .rightToLeft ? 1 - part : part
            return min(Int(place * CGFloat(steps)), steps - 1)
        }
    }

    extension View {
        func lumenLabScrub(count: Int, selection: Binding<Int?>, holds: Bool = false) -> some View {
            modifier(LumenLabScrub(steps: count, holds: holds, selection: selection))
        }
    }
#endif
