#if os(iOS)
    import SwiftUI

    /// A part of the hero arc.
    enum LumenHeroSide: Hashable, Sendable {
        case income
        case spending
    }

    /// The ink of the arc track and of the today tick. Increase Contrast makes them stronger.
    enum LumenHeroInk {
        static func track(_ contrast: ColorSchemeContrast) -> Color {
            Color.primary.opacity(contrast == .increased ? 0.30 : 0.12)
        }

        static func tick(_ contrast: ColorSchemeContrast) -> Color {
            Color.primary.opacity(contrast == .increased ? 1 : 0.9)
        }
    }

    /// The hero arc (docs/design/overview-visual-foundation.md, Halo). The whole arc is the income of the period.
    /// The lit part is the spending, in the colors of the mood. The tick is today's place in the period, so a lit
    /// part that ends before the tick shows spending behind the calendar. The arc fills when it first shows and
    /// fills again when `refill` changes (beat 3 of `LumenHeroMotion`). Reduce Motion shows the final arc at once.
    struct LumenHeroArc<Refill: Equatable>: View {
        /// The spending as a part of the income, from 0 to 1.
        let spentShare: Double
        /// The part of the period up to the end of today, from 0 to 1; nil outside the current period.
        let today: Double?
        let mood: LumenMood
        let refill: Refill
        @State private var shown = false
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            KeyframeAnimator(initialValue: 1.0, trigger: refill) { progress in
                LumenHeroArcBody(
                    spentShare: spentShare, today: today, mood: mood,
                    progress: reduceMotion ? 1 : (shown ? progress : 0))
            } keyframes: { _ in
                KeyframeTrack {
                    LinearKeyframe(0, duration: Motion.seconds(LumenHeroMotion.beat))
                    SpringKeyframe(
                        1, duration: Motion.seconds(LumenHeroMotion.fill),
                        spring: Motion.calmSpring(LumenHeroMotion.fill))
                }
            }
            .animation(reduceMotion ? nil : Motion.settle(), value: spentShare)
            .animation(reduceMotion ? nil : Motion.settle(), value: today)
            .onAppear {
                guard !shown else { return }
                if reduceMotion {
                    shown = true
                } else {
                    withAnimation(Motion.settle(LumenHeroMotion.fill).delay(Motion.seconds(LumenHeroMotion.beat))) {
                        shown = true
                    }
                }
            }
            .accessibilityHidden(true)
        }
    }

    /// A shallow arc through the two bottom corners and the top center of its frame.
    struct LumenArcShape: Shape {
        /// The half angle of the arc and the radius of its circle for a chord of `width` and a rise of `rise`.
        static func geometry(width: CGFloat, rise: CGFloat) -> (radius: CGFloat, half: CGFloat) {
            let rise = max(rise, 1)
            let radius = (width * width / 4 + rise * rise) / (2 * rise)
            return (radius, asin(min(1, width / 2 / radius)))
        }

        /// The point at `fraction` (0 leading, 1 trailing) of the arc in `rect`, and the angle of its normal.
        static func point(_ fraction: Double, in rect: CGRect) -> (point: CGPoint, angle: CGFloat) {
            let (radius, half) = geometry(width: rect.width, rise: rect.height)
            let angle = (CGFloat(fraction) * 2 - 1) * half
            return (
                CGPoint(x: rect.midX + radius * sin(angle), y: rect.minY + radius - radius * cos(angle)), angle
            )
        }

        func path(in rect: CGRect) -> Path {
            let (radius, half) = Self.geometry(width: rect.width, rise: rect.height)
            var path = Path()
            path.addArc(
                center: CGPoint(x: rect.midX, y: rect.minY + radius), radius: radius,
                startAngle: .radians(-.pi / 2 - half), endAngle: .radians(-.pi / 2 + half), clockwise: false)
            return path
        }
    }

    /// The share, the tick, and the fill progress are animatable, so a change sweeps along the arc; a path has no
    /// animatable data of its own.
    private struct LumenHeroArcBody: View, Animatable {
        var spentShare: Double
        var todayFraction: Double
        let showsToday: Bool
        let mood: LumenMood
        var progress: Double

        init(spentShare: Double, today: Double?, mood: LumenMood, progress: Double) {
            self.spentShare = spentShare
            todayFraction = today ?? 1
            showsToday = today != nil
            self.mood = mood
            self.progress = progress
        }

        var animatableData: AnimatablePair<Double, AnimatablePair<Double, Double>> {
            get { .init(spentShare, .init(todayFraction, progress)) }
            set {
                spentShare = newValue.first
                todayFraction = newValue.second.first
                progress = newValue.second.second
            }
        }

        @ScaledMetric(relativeTo: .body) private var line: CGFloat = 10
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.nativePalette) private var palette
        @Environment(\.layoutDirection) private var direction

        /// The rise of the arc over its chord.
        private let rise: CGFloat = 40

        var body: some View {
            let stops = mood.arc(tint: Lumen.tint(palette))
            let lit = max(0, min(1, spentShare)) * max(0, min(1, progress))
            GeometryReader { proxy in
                let rect = CGRect(origin: .zero, size: proxy.size).insetBy(dx: line / 2 + 2, dy: line / 2 + 2)
                let style = StrokeStyle(lineWidth: line, lineCap: .round)
                ZStack {
                    LumenArcShape().path(in: rect).stroke(LumenHeroInk.track(contrast), style: style)
                    if lit > 0.004 {
                        let head = LumenArcShape.point(lit, in: rect).point.x / max(proxy.size.width, 1)
                        LumenArcShape().path(in: rect).trimmedPath(from: 0, to: lit)
                            .stroke(
                                LinearGradient(
                                    colors: stops, startPoint: UnitPoint(x: 0, y: 0.5),
                                    endPoint: UnitPoint(x: 1, y: 0.5)),
                                style: style
                            )
                            // The lit part is the light of the hero: a bright core at its head and a soft glow.
                            .colorEffect(
                                NativeShaderLibrary.library.lumenArcGlow(.float2(proxy.size), .float(head))
                            )
                            .shadow(
                                color: stops[1].opacity(colorScheme == .dark ? 0.55 : 0.3), radius: line * 0.9)
                    }
                    if showsToday {
                        let mark = LumenArcShape.point(max(0, min(1, todayFraction)), in: rect)
                        Capsule()
                            .fill(LumenHeroInk.tick(contrast))
                            .frame(width: 3, height: line + 10)
                            .rotationEffect(.radians(mark.angle))
                            .position(mark.point)
                    }
                }
                // The arc runs with the reading direction, as a bar does.
                .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
            }
            .frame(height: rise + line + 4)
        }
    }
#endif
