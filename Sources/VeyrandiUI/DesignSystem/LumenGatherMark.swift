#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct LumenGatherPaint {
        static let height: CGFloat = 176
        static let flat: CGFloat = 44
        static let fan: ClosedRange<CGFloat> = 10...28
        static let rest = 0.8
        static let axis = 0.5
        static let out = 0.22
        static let stub: CGFloat = 7
        static let widest: CGFloat = 1.8
        static let margin: CGFloat = 4

        let gather: LumenGather
        let paint: LumenThreadPaint
        let color: Color
        let neutral: Color
        let flipped: Bool
        let size: CGSize

        private var inset: CGFloat { NativeChartValueMarker.diameter / 2 }
        private var span: CGFloat { max(size.width - 2 * inset, 1) }
        private var floor: CGFloat { gather.isFlat ? size.height / 2 : size.height - inset }
        private var fan: CGFloat { min(max(span / CGFloat(gather.count), Self.fan.lowerBound), Self.fan.upperBound) }

        private func across(_ distance: CGFloat) -> CGFloat {
            flipped ? size.width - inset - distance : inset + distance
        }

        private func reach(_ day: Int) -> CGFloat { CGFloat(gather.place(of: day)) * span }

        private func rise(_ level: Double) -> CGFloat { floor - CGFloat(level) * (floor - inset) }

        func point(on day: Int) -> CGPoint {
            CGPoint(x: across(reach(day)), y: rise(gather.level(on: day)))
        }

        private func chosen(_ stop: Int?) -> ClosedRange<Int>? {
            stop.flatMap { gather.stops.indices.contains($0) ? gather.stops[$0] : nil }
        }

        func day(of stop: Int?) -> Int {
            chosen(stop)?.upperBound ?? gather.now
        }

        var room: CGRect? {
            guard gather.guide.count == gather.count else { return nil }
            let day = max(gather.now, gather.count * 2 / 3)
            guard day < gather.count - 1 else { return nil }
            let top = rise(gather.guide[day...].min() ?? 0) + Self.margin
            let start = reach(day) + Self.margin
            guard top < floor - Self.margin, start < span else { return nil }
            return CGRect(
                x: flipped ? across(span) : across(start), y: top, width: span - start,
                height: floor - Self.margin - top)
        }

        func draw(_ selection: Int?, in context: inout GraphicsContext) {
            axis(in: &context)
            guard !gather.isFlat else {
                for stop in gather.stops.indices { stub(stop, lit: selection == stop, in: &context) }
                paint.head(at: point(on: gather.now), color: paint.ink, in: &context)
                return
            }
            let chosen = chosen(selection)
            guide(quiet: chosen != nil, in: &context)
            let lit = { (thread: LumenGather.Thread) in chosen?.contains(thread.days.lowerBound) == true }
            for thread in gather.threads where !lit(thread) {
                stroke(thread, strength: chosen == nil ? Self.rest : Self.out, lit: false, in: &context)
            }
            for thread in gather.threads where lit(thread) { stroke(thread, strength: 1, lit: true, in: &context) }
        }

        private func axis(in context: inout GraphicsContext) {
            let now = reach(gather.now)
            context.stroke(
                line(from: 0, to: now), with: .color(paint.ink.opacity(paint.plain ? 1 : Self.axis)),
                style: paint.style())
            if now < span {
                context.stroke(
                    line(from: now, to: span), with: .color(paint.ink.opacity(Self.out)), style: paint.style())
            }
        }

        private func line(from start: CGFloat, to end: CGFloat) -> Path {
            Path { path in
                path.move(to: CGPoint(x: across(start), y: floor))
                path.addLine(to: CGPoint(x: across(end), y: floor))
            }
        }

        private func stub(_ stop: Int, lit: Bool, in context: inout GraphicsContext) {
            let foot = across(reach(gather.stops[stop].upperBound))
            let path = Path { path in
                path.move(to: CGPoint(x: foot, y: floor))
                path.addLine(to: CGPoint(x: foot, y: floor - Self.stub))
            }
            context.stroke(
                path, with: .color(paint.ink.opacity(lit || paint.plain ? 1 : 0.7)), style: paint.style(lit: lit))
        }

        private func stroke(
            _ thread: LumenGather.Thread, strength: Double, lit: Bool, in context: inout GraphicsContext
        ) {
            let first = thread.days.lowerBound
            let last = thread.days.upperBound
            let height = rise(thread.level)
            let start = reach(first)
            let head = CGPoint(x: across(start), y: height)
            let before = rise(first == 0 ? 0 : gather.level(on: first - 1))
            let path = Path { path in
                path.move(to: CGPoint(x: across(start - fan), y: before))
                bend(to: head, in: &path)
                path.addLine(to: CGPoint(x: across(reach(last)), y: height))
                if last < gather.now { bend(to: point(on: last + 1), in: &path) }
            }
            let ink = paint.plain ? (strength == Self.out ? paint.dim : 1) : strength
            context.stroke(path, with: .color(paint.ink.opacity(ink)), style: paint.style(lit: lit))
            paint.head(
                at: head, color: paint.plain ? paint.ink : color.opacity(strength == Self.out ? 0.35 : 1), in: &context)
        }

        private func bend(to end: CGPoint, in path: inout Path) {
            guard let start = path.currentPoint else { return }
            let middle = (start.x + end.x) / 2
            path.addCurve(
                to: end, control1: CGPoint(x: middle, y: start.y), control2: CGPoint(x: middle, y: end.y))
        }

        private func guide(quiet: Bool, in context: inout GraphicsContext) {
            guard gather.guide.count == gather.count else { return }
            var path = Path()
            path.move(to: CGPoint(x: across(0), y: floor))
            for day in gather.guide.indices {
                path.addLine(to: CGPoint(x: across(reach(day)), y: rise(gather.guide[day])))
            }
            let edge = path
            path.addLine(to: CGPoint(x: across(span), y: floor))
            context.fill(
                path, with: .color(paint.ink.opacity(NativeChartStyle.trackOpacity(paint.dark ? .dark : .light))))
            context.stroke(
                edge, with: .color(neutral.opacity(quiet && !paint.plain ? Self.axis : 1)),
                style: StrokeStyle(
                    lineWidth: NativeChartStyle.earlierLineWidth + (paint.plain ? 1 : 0), lineCap: .round,
                    lineJoin: .round))
        }
    }

    struct LumenGatherMark: View {
        let gather: LumenGather
        let color: Color
        let track: String?
        @Binding var selection: Int?
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.layoutDirection) private var direction
        @Environment(\.nativePalette) private var palette
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @ScaledMetric(relativeTo: .body) private var stroke = LumenThreadPaint.line

        var body: some View {
            GeometryReader { geometry in
                let paint = paint(geometry.size)
                Canvas { context, _ in
                    context.drawLayer { paint.draw(selection, in: &$0) }
                }
                if let track, let room = paint.room { label(track, in: room) }
                ZStack {
                    if let selection { NativeChartValueMarker().position(paint.point(on: paint.day(of: selection))) }
                }
                .animation(reduceMotion ? nil : Motion.settle(Motion.fast), value: selection)
                touch(geometry.size.width)
            }
            .environment(\.layoutDirection, .leftToRight)
            .frame(height: gather.isFlat ? LumenGatherPaint.flat : LumenGatherPaint.height)
            .nativeScrubHaptic(selection)
        }

        private func label(_ track: String, in room: CGRect) -> some View {
            ViewThatFits(in: [.horizontal, .vertical]) {
                Text(verbatim: track).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk).lineLimit(1)
                Color.clear.frame(width: 0, height: 0)
            }
            .frame(
                width: room.width, height: room.height,
                alignment: direction == .rightToLeft ? .bottomLeading : .bottomTrailing
            )
            .position(x: room.midX, y: room.midY)
        }

        private func paint(_ size: CGSize) -> LumenGatherPaint {
            let colors = OverviewColors(palette: palette)
            return LumenGatherPaint(
                gather: gather,
                paint: .init(
                    ink: colors.ink, tint: Lumen.tint(palette), dark: colorScheme == .dark,
                    plain: contrast == .increased, line: min(stroke, LumenGatherPaint.widest)),
                color: color, neutral: colors.neutral, flipped: direction == .rightToLeft, size: size)
        }

        private func touch(_ width: CGFloat) -> some View {
            let stop: (CGPoint) -> Int? = { point in
                let inset = NativeChartValueMarker.diameter / 2
                guard width > 2 * inset else { return nil }
                let part = Double((point.x - inset) / (width - 2 * inset))
                return gather.nearest(to: direction == .rightToLeft ? 1 - part : part)
            }
            return Color.clear.contentShape(.rect)
                .gesture(
                    SpatialTapGesture().onEnded { tap in
                        guard let near = stop(tap.location) else { return }
                        selection = near == selection ? nil : near
                    }
                )
                .gesture(LumenGatherHold { selection = stop($0) ?? selection })
        }
    }

    private struct LumenGatherHold: UIGestureRecognizerRepresentable {
        let moved: (CGPoint) -> Void

        func makeUIGestureRecognizer(context: Context) -> UILongPressGestureRecognizer {
            let recognizer = UILongPressGestureRecognizer()
            recognizer.minimumPressDuration = 0.25
            return recognizer
        }

        func handleUIGestureRecognizerAction(_ recognizer: UILongPressGestureRecognizer, context: Context) {
            guard recognizer.state == .began || recognizer.state == .changed else { return }
            moved(context.converter.localLocation)
        }
    }
#endif
