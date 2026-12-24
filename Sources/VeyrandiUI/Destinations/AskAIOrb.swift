import SwiftUI

enum AskAIOrbShape {
    static let floor = 1.0
    private static let spread = 0.4

    static func frame(rise: Double, time: Double) -> OrbFrame {
        let whole = OrbGeometry.frame(state: .weaving, size: .regular, time: time)
        guard rise < 1 else { return whole }
        return OrbFrame(dots: whole.dots.map { settled($0, rise: rise) })
    }

    private static func settled(_ dot: OrbDot, rise: Double) -> OrbDot {
        let turn = min(max((dot.point.horizontal + 1) / 2, 0), 1) * spread
        let part = Motion.phase(rise, in: turn...(turn + 1 - spread))
        var point = dot.point
        point.vertical = floor + (point.vertical - floor) * part
        return OrbDot(point: point, radius: dot.radius, opacity: dot.opacity, visibility: dot.visibility)
    }

    struct Landing: Equatable {
        let dot: OrbDot
        let start: CGPoint
        let end: CGPoint
        let arrival: Double

        func place(at progress: Double) -> CGPoint {
            let part = Motion.phase(progress, in: 0...arrival)
            return CGPoint(x: start.x + (end.x - start.x) * part, y: start.y + (end.y - start.y) * part)
        }

        func opacity(at progress: Double) -> Double {
            dot.opacity * dot.visibility * (1 - Motion.phase(progress, in: (arrival - 0.08)...(arrival + 0.12)))
        }
    }

    static func arrival(at place: Double) -> Double { 0.3 + 0.56 * place }

    static func ink(at place: Double, progress: Double) -> Double {
        let landing = arrival(at: place)
        return Motion.phase(progress, in: (landing - 0.08)...(landing + 0.12))
    }

    static func landings(in size: CGSize, line: Double, orb: Double) -> [Landing] {
        guard size.width > 0, size.height > 0, line > 0 else { return [] }
        let lines = max(1, Int((size.height / line).rounded(.down)))
        let dots = frame(rise: 1, time: OrbGeometry.representativeTime).dots
        let scale = orb * 0.38
        return dots.enumerated().map { index, dot in
            let row = index % lines
            let across = (Double(index) * 0.618_033_988_75).truncatingRemainder(dividingBy: 1)
            return Landing(
                dot: dot,
                start: CGPoint(
                    x: orb / 2 + dot.point.horizontal * scale, y: orb / 2 + dot.point.vertical * scale),
                end: CGPoint(x: across * size.width, y: (Double(row) + 0.5) * size.height / Double(lines)),
                arrival: arrival(at: (Double(row) + 0.5) / Double(lines)))
        }
    }
}

#if os(iOS)
    struct AskAIOrb: View {
        var awake = true
        var moves = false
        var thinking = false
        var running = true
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            ZStack {
                if thinking {
                    ThinkingOrb(state: .weaving, isActive: running).transition(.identity)
                } else {
                    AskAIRestingOrb(rise: awake ? 1 : 0, time: reduceMotion ? OrbGeometry.representativeTime : 0)
                        .animation(moves ? Motion.lumen : nil, value: awake)
                        .transition(.identity)
                }
            }
            .geometryGroup()
        }
    }

    private struct AskAIRestingOrb: View, Animatable {
        var rise: Double
        let time: Double

        var animatableData: Double {
            get { rise }
            set { rise = newValue }
        }

        var body: some View {
            OrbDrawing(frame: AskAIOrbShape.frame(rise: rise, time: time), size: .regular)
                .frame(width: ThinkingOrbSize.regular.points, height: ThinkingOrbSize.regular.points)
                .accessibilityHidden(true)
                .allowsHitTesting(false)
        }
    }

    struct AskAIOrbPlace: PreferenceKey {
        static let defaultValue: Anchor<CGRect>? = nil
        static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
            value = nextValue() ?? value
        }
    }

    struct AskAIOrbSlot: View {
        var body: some View {
            Color.clear
                .frame(width: ThinkingOrbSize.regular.points, height: ThinkingOrbSize.regular.points)
                .anchorPreference(key: AskAIOrbPlace.self, value: .bounds) { $0 }
                .accessibilityHidden(true)
        }
    }

    extension View {
        func askAIOrb(_ orb: AskAIOrb, shown: Bool) -> some View {
            overlayPreferenceValue(AskAIOrbPlace.self) { place in
                GeometryReader { proxy in
                    if shown, let place {
                        let frame = proxy[place]
                        orb.position(x: frame.midX, y: frame.midY)
                    }
                }
                .environment(\.layoutDirection, .leftToRight)
                .allowsHitTesting(false)
            }
        }

        func askAIArrival(_ begin: (() -> Void)?) -> some View { modifier(AskAIArrival(begin: begin)) }
    }

    private struct AskAIArrival: ViewModifier {
        let begin: (() -> Void)?
        @State private var progress: Double?
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @ScaledMetric(relativeTo: .body) private var line = 24.0

        func body(content: Content) -> some View {
            content
                .modifier(
                    AskAIArrivalFront(progress: progress ?? (begin == nil ? 1 : 0), line: line, still: reduceMotion)
                )
                .onAppear {
                    guard let begin, progress == nil else { return }
                    withAnimation(Motion.settle(reduceMotion ? Motion.reduced : Motion.long)) {
                        progress = 1
                    }
                    begin()
                }
        }
    }

    private struct AskAIArrivalFront: ViewModifier, Animatable {
        var progress: Double
        let line: Double
        let still: Bool

        var animatableData: Double {
            get { progress }
            set { progress = newValue }
        }

        private static let bleed: CGFloat = 32
        private static let slice: CGFloat = 4

        func body(content: Content) -> some View {
            content
                .opacity(still ? progress : 1)
                .mask { mask }
                .overlay {
                    if progress < 1, !still {
                        Canvas { [progress, line] context, size in
                            let landings = AskAIOrbShape.landings(
                                in: size, line: line, orb: ThinkingOrbSize.regular.points)
                            for landing in landings {
                                let center = landing.place(at: progress)
                                let radius = landing.dot.radius
                                context.fill(
                                    Path(
                                        ellipseIn: CGRect(
                                            x: center.x - radius, y: center.y - radius, width: radius * 2,
                                            height: radius * 2)),
                                    with: .color(.primary.opacity(landing.opacity(at: progress))))
                            }
                        }
                        .flipsForRightToLeftLayoutDirection(true)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                    }
                }
        }

        @ViewBuilder private var mask: some View {
            if progress < 1, !still {
                Canvas { [progress] context, size in
                    for top in stride(from: 0, to: size.height, by: Self.slice) {
                        let place = (top + Self.slice / 2) / size.height
                        context.fill(
                            Path(CGRect(x: 0, y: top, width: size.width, height: Self.slice)),
                            with: .color(.black.opacity(AskAIOrbShape.ink(at: place, progress: progress))))
                    }
                }
            } else {
                Color.black.padding(-Self.bleed)
            }
        }
    }
#endif
