#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct NativeTimeRing: View {
        let passed: Double?
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            ZStack {
                NativeTimeRingThread(passed: passed ?? 0, isRunning: passed != nil)
                    .id(reduceMotion ? passed : nil).transition(.opacity)
            }
            .animation(Motion.settle(reduceMotion ? Motion.reduced : Motion.long), value: passed)
            .geometryGroup()
            .accessibilityHidden(true)
        }
    }

    private struct NativeTimeRingThread: View, Animatable {
        var passed: Double
        let isRunning: Bool
        @Environment(\.colorScheme) private var scheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.nativePalette) private var palette
        @ScaledMetric(relativeTo: .body) private var stroke = LumenThreadPaint.line
        private let bleed = LumenThreadPaint.glowBlur * 2

        var animatableData: Double {
            get { passed }
            set { passed = newValue }
        }

        var body: some View {
            let paint = LumenThreadPaint(
                ink: OverviewColors(palette: palette).ink, tint: Lumen.tint(palette), dark: scheme == .dark,
                plain: contrast == .increased, line: min(stroke, LumenReserveLook.weightLimit))
            Canvas { [passed, isRunning, bleed] context, size in
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                let radius = min(size.width, size.height) / 2 - bleed - paint.headSide / 2
                let arc = { (start: Double, end: Double) in
                    Path {
                        $0.addArc(
                            center: center, radius: radius, startAngle: .degrees(360 * start - 90),
                            endAngle: .degrees(360 * end - 90), clockwise: false)
                    }
                }
                context.stroke(
                    arc(passed, 1), with: .color(paint.ink.opacity(paint.dim)),
                    style: .init(lineWidth: paint.weight(), lineCap: .round, dash: LumenThreadPaint.dash))
                guard isRunning else { return }
                context.stroke(arc(0, passed), with: .color(paint.ink), style: paint.style())
                let angle = (360 * passed - 90) * .pi / 180
                paint.head(
                    at: CGPoint(x: center.x + radius * cos(angle), y: center.y + radius * sin(angle)),
                    color: paint.tint, in: &context)
            }
            .padding(-bleed)
        }
    }
#endif
