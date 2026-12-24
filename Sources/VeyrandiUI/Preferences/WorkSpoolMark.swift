#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct WorkSpoolMark: View {
        enum Face: Equatable {
            case unset
            case hidden
            case time(WorkSpool)
        }

        let face: Face
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        private var spool: WorkSpool? {
            guard case .time(let spool) = face else { return nil }
            return spool
        }

        var body: some View {
            WorkSpoolPaint { paint in
                ZStack {
                    WorkSpoolTrack(open: face == .unset, paint: paint)
                    if face != .hidden {
                        WorkSpoolThread(turns: spool?.turns ?? 0, marks: spool?.marks ?? 0, paint: paint)
                            .id(reduceMotion ? spool : nil)
                            .transition(.asymmetric(insertion: .opacity, removal: reduceMotion ? .opacity : .identity))
                    }
                }
            }
            .frame(width: WorkSpoolThread.side, height: WorkSpoolThread.side)
            .animation(face == .hidden ? nil : Motion.fade, value: face == .hidden)
        }
    }

    private struct WorkSpoolPaint<Content: View>: View {
        @ViewBuilder let content: (LumenThreadPaint) -> Content
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.colorScheme) private var scheme
        @Environment(\.nativePalette) private var palette
        @ScaledMetric(relativeTo: .body) private var line = LumenThreadPaint.line

        var body: some View {
            content(
                LumenThreadPaint(
                    tint: Lumen.tint(palette), dark: scheme == .dark, plain: contrast == .increased,
                    line: min(line, WorkSpoolThread.pitch / 2))
            )
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityHidden(true)
        }
    }

    extension LumenThreadPaint {
        fileprivate var out: Color {
            ink.opacity(plain ? NativeChartStyle.dimOpacity : NativeChartStyle.trackOpacity(dark ? .dark : .light))
        }
    }

    private struct WorkSpoolTrack: View {
        let open: Bool
        let paint: LumenThreadPaint

        var body: some View {
            Canvas { [open, paint] context, size in
                var style = paint.style()
                if open { style.dash = LumenThreadPaint.dash }
                let spiral = WorkSpoolThread.spiral(in: size)
                context.stroke(
                    WorkSpoolThread.path(spiral.points(from: 0, to: WorkSpool.day)),
                    with: .color(open ? paint.ink.opacity(paint.dim) : paint.out), style: style)
            }
        }
    }

    private struct WorkSpoolThread: View, Animatable {
        static let side: CGFloat = 184
        static let pitch: CGFloat = 6.5
        private static let start: CGFloat = 74
        private static let reach: ClosedRange<CGFloat> = 83...89

        var turns: Double
        var marks: Double
        let paint: LumenThreadPaint

        var animatableData: AnimatablePair<Double, Double> {
            get { .init(turns, marks) }
            set { turns = newValue.first; marks = newValue.second }
        }

        var body: some View {
            Canvas { [turns, marks, paint] context, size in
                let spiral = Self.spiral(in: size)
                context.stroke(
                    Self.path(spiral.points(from: 1, to: turns)), with: .color(paint.ink.opacity(paint.spent)),
                    style: paint.style())
                context.stroke(
                    Self.path(spiral.points(from: 0, to: min(turns, 1))), with: .color(paint.tint),
                    style: paint.style(lit: true))
                for index in 0..<Int(max(marks, 0).rounded(.up)) {
                    let part = min(marks - Double(index), 1)
                    context.stroke(
                        Self.mark(index, part: part, center: spiral.center), with: .color(paint.ink),
                        style: paint.style())
                }
                if turns > 0 {
                    paint.head(at: spiral.point(at: turns), color: turns > 1 ? paint.ink : paint.tint, in: &context)
                }
            }
        }

        static func spiral(in size: CGSize) -> WorkSpool.Spiral {
            .init(
                center: CGPoint(x: size.width / 2, y: size.height / 2), outer: start,
                inner: start - pitch * WorkSpool.day)
        }

        static func path(_ points: [CGPoint]) -> Path {
            var path = Path()
            path.addLines(points)
            return path
        }

        private static func mark(_ index: Int, part: Double, center: CGPoint) -> Path {
            let angle = WorkSpool.angle(ofMark: index)
            let end = reach.lowerBound + (reach.upperBound - reach.lowerBound) * part
            return path(
                [reach.lowerBound, end].map { CGPoint(x: center.x + cos(angle) * $0, y: center.y + sin(angle) * $0) })
        }
    }

    struct WorkSpoolGlyph: View {
        enum Unit {
            case hour
            case day
        }

        let unit: Unit
        @ScaledMetric(relativeTo: .body) private var side: CGFloat = 18

        var body: some View {
            WorkSpoolPaint { paint in
                Canvas { [unit, paint] context, size in
                    let center = CGPoint(x: size.width / 2, y: size.height / 2)
                    switch unit {
                    case .hour:
                        let turn = WorkSpool.Spiral(
                            center: center, outer: size.width * 0.46, inner: -size.width * 1.14)
                        context.stroke(
                            WorkSpoolThread.path(turn.points(from: 0, to: 1)), with: .color(paint.tint),
                            style: paint.style(lit: true))
                    case .day:
                        context.stroke(
                            WorkSpoolThread.path(
                                [-0.2, 0.2].map { CGPoint(x: center.x, y: center.y + size.height * $0) }),
                            with: .color(paint.ink), style: paint.style())
                    }
                }
            }
            .frame(width: side, height: side)
        }
    }
#endif
