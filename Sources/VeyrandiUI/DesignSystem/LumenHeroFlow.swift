#if os(iOS)
    import SwiftUI

    /// A part of the hero arc.
    enum LumenHeroSide: Hashable, Sendable {
        case income
        case spending
    }

    /// The ink of the arc track, of its elapsed part, and of the today tick. Increase Contrast makes them stronger.
    enum LumenHeroInk {
        static func track(_ contrast: ColorSchemeContrast) -> Color {
            Color.primary.opacity(contrast == .increased ? 0.30 : 0.12)
        }

        /// The added ink of the track from its start to today: the part of the period that is over.
        static func elapsed(_ contrast: ColorSchemeContrast) -> Color {
            Color.primary.opacity(contrast == .increased ? 0.25 : 0.10)
        }

        static func tick(_ contrast: ColorSchemeContrast) -> Color {
            Color.primary.opacity(contrast == .increased ? 1 : 0.9)
        }
    }

    /// The two forms of the hero arc.
    enum LumenArcForm: Hashable, Sendable {
        /// A shallow arc under the hero text: the card hero and the accessibility text sizes.
        case band
        /// An arch around the caption and the figure: the lead hero. The arch takes the height of its frame.
        case halo
    }

    /// The hero arc (docs/design/overview-visual-foundation.md, Halo). The whole arc is the income of the period.
    /// The lit part is the spending, in the colors of the mood. The tick is today's place in the period, and the
    /// track is stronger up to the tick, so a lit part that ends before the tick shows spending behind the
    /// calendar. The arc fills when it first shows and fills again when `refill` changes (beat 3 of
    /// `LumenHeroMotion`). Reduce Motion shows the final arc at once.
    struct LumenHeroArc<Refill: Equatable>: View {
        /// The spending as a part of the income, from 0 to 1.
        let spentShare: Double
        /// The part of the period up to the end of today, from 0 to 1; nil outside the current period.
        let today: Double?
        let mood: LumenMood
        var form = LumenArcForm.band
        let refill: Refill
        @State private var shown = false
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            KeyframeAnimator(initialValue: 1.0, trigger: refill) { progress in
                LumenHeroArcBody(
                    spentShare: spentShare, today: today, mood: mood, form: form,
                    progress: reduceMotion ? 1 : (shown ? progress : 0))
            } keyframes: { _ in
                KeyframeTrack {
                    LinearKeyframe(0, duration: Motion.seconds(LumenHeroMotion.beat))
                    SpringKeyframe(
                        1, duration: Motion.seconds(LumenHeroMotion.fill),
                        spring: Motion.calmSpring(LumenHeroMotion.fill))
                }
            }
            .animation(reduceMotion ? nil : Motion.settle(LumenHeroMotion.fill), value: spentShare)
            .animation(reduceMotion ? nil : Motion.settle(LumenHeroMotion.fill), value: today)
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

    /// The line of the hero arc in its frame: from the bottom leading corner, over the top center, to the bottom
    /// trailing corner. The band is a part of a circle. The halo is a half of a superellipse, so its shoulders are
    /// wide and a wide figure fits under it.
    struct LumenArcShape: Shape {
        var form = LumenArcForm.band

        /// The exponent of the halo: 2 is an ellipse; a larger value gives wider shoulders.
        private static let haloExponent: CGFloat = 2.4
        /// The line segments of the halo; one segment is shorter than 9 pt on a phone.
        private static let haloSteps = 120

        /// The half angle of the band and the radius of its circle for a chord of `width` and a rise of `rise`.
        static func geometry(width: CGFloat, rise: CGFloat) -> (radius: CGFloat, half: CGFloat) {
            let rise = max(rise, 1)
            let radius = (width * width / 4 + rise * rise) / (2 * rise)
            return (radius, asin(min(1, width / 2 / radius)))
        }

        /// The points of the halo from its leading foot to its trailing foot.
        private static func haloPoints(in rect: CGRect) -> [CGPoint] {
            let power = 2 / haloExponent
            return (0...haloSteps).map { step in
                let angle = CGFloat.pi * (1 - CGFloat(step) / CGFloat(haloSteps))
                let cosine = cos(angle)
                return CGPoint(
                    x: rect.midX + rect.width / 2 * (cosine < 0 ? -1 : 1) * pow(abs(cosine), power),
                    y: rect.maxY - rect.height * pow(abs(sin(angle)), power))
            }
        }

        /// The point at `fraction` of the length of the arc in `rect` (0 leading, 1 trailing), and the angle of the
        /// arc at that point (0 at the top center).
        static func point(
            _ fraction: Double, in rect: CGRect, form: LumenArcForm = .band
        ) -> (point: CGPoint, angle: CGFloat) {
            switch form {
            case .band:
                let (radius, half) = geometry(width: rect.width, rise: rect.height)
                let angle = (CGFloat(fraction) * 2 - 1) * half
                return (
                    CGPoint(x: rect.midX + radius * sin(angle), y: rect.minY + radius - radius * cos(angle)), angle
                )
            case .halo:
                let points = haloPoints(in: rect)
                let lengths = zip(points, points.dropFirst()).map { hypot($1.x - $0.x, $1.y - $0.y) }
                var left = CGFloat(max(0, min(1, fraction))) * lengths.reduce(0, +)
                for (index, length) in lengths.enumerated() {
                    guard left <= length || index == lengths.count - 1 else {
                        left -= length
                        continue
                    }
                    let (start, end) = (points[index], points[index + 1])
                    let part = length > 0 ? min(1, left / length) : 0
                    return (
                        CGPoint(x: start.x + (end.x - start.x) * part, y: start.y + (end.y - start.y) * part),
                        atan2(end.y - start.y, end.x - start.x)
                    )
                }
                return (CGPoint(x: rect.minX, y: rect.maxY), -.pi / 2)
            }
        }

        func path(in rect: CGRect) -> Path {
            var path = Path()
            switch form {
            case .band:
                let (radius, half) = Self.geometry(width: rect.width, rise: rect.height)
                path.addArc(
                    center: CGPoint(x: rect.midX, y: rect.minY + radius), radius: radius,
                    startAngle: .radians(-.pi / 2 - half), endAngle: .radians(-.pi / 2 + half), clockwise: false)
            case .halo:
                path.addLines(Self.haloPoints(in: rect))
            }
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
        let form: LumenArcForm
        var progress: Double

        init(spentShare: Double, today: Double?, mood: LumenMood, form: LumenArcForm, progress: Double) {
            self.spentShare = spentShare
            todayFraction = today ?? 1
            showsToday = today != nil
            self.mood = mood
            self.form = form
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

        @ScaledMetric(relativeTo: .body) private var bandLine: CGFloat = 10
        @ScaledMetric(relativeTo: .body) private var haloLine: CGFloat = 8
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.nativePalette) private var palette
        @Environment(\.layoutDirection) private var direction

        /// The rise of the band over its chord.
        private let rise: CGFloat = 40

        var body: some View {
            let line = form == .halo ? haloLine : bandLine
            GeometryReader { proxy in
                let rect = CGRect(origin: .zero, size: proxy.size).insetBy(dx: line / 2 + 2, dy: line / 2 + 2)
                let arc = LumenArcShape(form: form).path(in: rect)
                let style = StrokeStyle(lineWidth: line, lineCap: .round, lineJoin: .round)
                let today = max(0, min(1, todayFraction))
                ZStack {
                    arc.stroke(LumenHeroInk.track(contrast), style: style)
                    if showsToday {
                        arc.trimmedPath(from: 0, to: today).stroke(LumenHeroInk.elapsed(contrast), style: style)
                    }
                    light(arc, in: rect, width: proxy.size.width, style: style)
                    if showsToday {
                        let mark = LumenArcShape.point(today, in: rect, form: form)
                        Capsule()
                            .fill(LumenHeroInk.tick(contrast))
                            .frame(width: 3, height: line + 10)
                            .rotationEffect(.radians(mark.angle))
                            .position(mark.point)
                    }
                }
                // The arc runs with the reading direction, as a bar does. SwiftUI mirrors a path and a position in a
                // right-to-left layout, but not a shader, so the arc draws left to right and mirrors as one image.
                .environment(\.layoutDirection, .leftToRight)
                .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
            }
            .frame(height: form == .band ? rise + line + 4 : nil)
        }

        /// The lit part: the light of the hero. A bright core at its head, a soft glow, and a wide weak bloom
        /// that lights the page around it. Increase Contrast keeps the plain stroke and the glow.
        @ViewBuilder private func light(
            _ arc: Path, in rect: CGRect, width: CGFloat, style: StrokeStyle
        ) -> some View {
            let stops = mood.arc(tint: Lumen.tint(palette))
            let lit = max(0, min(1, spentShare)) * max(0, min(1, progress))
            if lit > 0.004 {
                let dark = colorScheme == .dark
                let head = LumenArcShape.point(lit, in: rect, form: form).point.x / max(width, 1)
                let bloom = contrast == .increased ? 0 : (dark ? 0.26 : 0.12)
                arc.trimmedPath(from: 0, to: lit)
                    .stroke(
                        // The colors run from the start of the arc to the head of the light, so the head has the
                        // color of the spending mark in the legend at each share.
                        LinearGradient(
                            colors: stops, startPoint: UnitPoint(x: 0, y: 0.5),
                            endPoint: UnitPoint(x: max(head, 0.05), y: 0.5)),
                        style: style
                    )
                    .colorEffect(
                        NativeShaderLibrary.library.lumenArcGlow(.float2(width, rect.height), .float(head))
                    )
                    .shadow(color: stops[1].opacity(dark ? 0.55 : 0.3), radius: style.lineWidth * 0.9)
                    .shadow(color: stops[1].opacity(bloom), radius: style.lineWidth * 3)
            }
        }
    }
#endif
