#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct LumenReserveLook: Equatable, Sendable {
        static let pad: CGFloat = 6
        static let tail: CGFloat = 36
        static let lift: CGFloat = 1.2
        static let glow = 0.55
        static let weightLimit: CGFloat = 2.6

        let reserve: LumenReserve
        let ends: [Double?]
        let starts: [Double]
        let tracks: [Double]
        let mood: LumenMood
        let paint: LumenThreadPaint
        let neutral: Color
        let negative: Color
        let hidden: Bool

        init(
            reserve: LumenReserve, mood: LumenMood, paint: LumenThreadPaint, neutral: Color, negative: Color,
            hidden: Bool
        ) {
            let shows = reserve.hasData && !hidden
            self.reserve = reserve
            self.mood = mood
            self.paint = paint
            self.neutral = neutral
            self.negative = negative
            self.hidden = hidden
            ends = shows ? reserve.ends : []
            starts = shows ? reserve.starts : []
            tracks = (0..<LumenHeroThreads.count).map(reserve.trackEnd)
        }

        var shows: Bool { reserve.hasData && !hidden }
        var arc: [Color] { paint.arc(mood) }
        var pitch: CGFloat { min(max(4, paint.line * 2.86), 6) }
        var lit: Int { shows ? reserve.lit(spent: reserve.total) : 0 }
        var runs: Bool { lit > 0 || !starts.isEmpty }
        var below: CGFloat { starts.isEmpty ? 0 : CGFloat(starts.count) + 1 }
        var height: CGFloat { Self.pad * 2 + pitch * (CGFloat(LumenHeroThreads.count) + below) }

        func scene(width: CGFloat) -> LumenReserveScene {
            LumenReserveScene(look: self, width: width)
        }
    }

    struct LumenReserveScene: Sendable {
        let look: LumenReserveLook
        let width: CGFloat

        private var reserve: LumenReserve { look.reserve }
        private var paint: LumenThreadPaint { look.paint }
        private var pitch: CGFloat { look.pitch }
        private var top: CGFloat { LumenReserveLook.pad }
        private var base: CGFloat { top + pitch * CGFloat(LumenHeroThreads.count) }
        private var today: CGFloat { place(Double(reserve.elapsed)) }

        var zone: CGRect {
            guard width.isFinite, width > 0, let first = look.starts.first else { return .zero }
            let start = place(first)
            return CGRect(x: start - 10, y: base - 2, width: today - start + 20, height: look.height - base + 2)
        }

        func point(day: Int) -> CGPoint? {
            guard look.shows, reserve.spent.indices.contains(day) else { return nil }
            return CGPoint(x: place(Double(day + 1)), y: depth(reserve.spent[day]))
        }

        func place(_ day: Double) -> CGFloat { width * CGFloat(day) / CGFloat(max(reserve.days, 1)) }
        private func level(_ thread: Int) -> CGFloat { base - pitch * (CGFloat(thread) + 0.5) }
        private func under(_ thread: Int) -> CGFloat { base + pitch * (CGFloat(thread) + 0.5) }
        private func depth(_ amount: Double) -> CGFloat { top + pitch * CGFloat(reserve.depth(amount)) }

        private func stop(_ thread: Int) -> CGFloat {
            guard look.shows else { return 0 }
            return look.ends[thread].map { place($0) } ?? today
        }

        private func line(_ level: CGFloat, _ start: CGFloat, _ end: CGFloat) -> Path {
            var path = Path()
            path.move(to: CGPoint(x: start, y: level))
            path.addLine(to: CGPoint(x: end, y: level))
            return path
        }

        private var bundle: Path {
            var path = Path()
            for thread in 0..<LumenHeroThreads.count {
                let stop = stop(thread)
                if stop > 0 { path.addPath(line(level(thread), 0, stop)) }
            }
            return path
        }

        private var curve: Path {
            let flow = LumenReserveFlow(spent: reserve.spent)
            var path = Path()
            path.addLines(
                stride(from: 0.0, through: Double(reserve.elapsed), by: 0.25).map {
                    CGPoint(x: place($0), y: depth(flow.amount(at: $0)))
                })
            return path
        }

        private func color(at stop: CGFloat) -> Color {
            look.arc[0].mix(with: look.arc[1], by: today > 0 ? min(stop / today, 1) : 0)
        }

        func drawGlow(in context: inout GraphicsContext) {
            let bundle = bundle
            guard width > 0, !bundle.isEmpty else { return }
            let halo = Gradient(stops: [
                .init(color: look.arc[1].opacity(0), location: 0.15), .init(color: look.arc[1], location: 0.9),
            ])
            context.opacity = LumenReserveLook.glow
            context.addFilter(.blur(radius: LumenThreadPaint.glowBlur))
            context.stroke(
                bundle, with: .linearGradient(halo, startPoint: .zero, endPoint: CGPoint(x: today, y: 0)),
                style: StrokeStyle(lineWidth: paint.glowWeight, lineCap: .round))
        }

        func drawTracks(in context: inout GraphicsContext) {
            guard width > 0 else { return }
            var tracks = Path()
            for thread in 0..<LumenHeroThreads.count {
                let (start, far) = (stop(thread), place(look.tracks[thread]))
                if far > start { tracks.addPath(line(level(thread), start, far)) }
            }
            context.stroke(tracks, with: .color(paint.ink.opacity(paint.dim)), style: paint.style())
            for thread in 0..<LumenHeroThreads.count where look.shows && look.ends[thread] != nil {
                drawTrace(thread, in: &context)
            }
            context.stroke(
                line(base, 0, width), with: .color(look.neutral),
                style: StrokeStyle(lineWidth: NativeChartStyle.ruleWidth))
            guard look.shows else { return }
            var above = context
            above.clip(to: Path(CGRect(x: 0, y: 0, width: width, height: base + 0.5)))
            above.stroke(
                curve, with: .color(paint.ink.opacity(NativeChartStyle.guideOpacity)),
                style: StrokeStyle(lineWidth: paint.plain ? 2 : 1, lineJoin: .round))
        }

        private func drawTrace(_ thread: Int, in context: inout GraphicsContext) {
            let start = stop(thread)
            let end = min(start + LumenReserveLook.tail, today)
            guard end > start else { return }
            let level = level(thread)
            let lift = pitch * LumenReserveLook.lift * (end - start) / LumenReserveLook.tail
            let color = color(at: start)
            var path = Path()
            path.move(to: CGPoint(x: start, y: level))
            path.addQuadCurve(to: CGPoint(x: end, y: level - lift), control: CGPoint(x: (start + end) / 2, y: level))
            context.stroke(
                path,
                with: .linearGradient(
                    Gradient(colors: [color.opacity(0.95), color.opacity(0)]),
                    startPoint: CGPoint(x: start, y: 0), endPoint: CGPoint(x: start + LumenReserveLook.tail, y: 0)),
                style: StrokeStyle(lineWidth: paint.weight(), lineCap: .butt))
        }

        func drawLit(in context: inout GraphicsContext) {
            let bundle = bundle
            guard width > 0, !bundle.isEmpty else { return }
            let light = Gradient(stops: [
                .init(color: look.arc[0].opacity(paint.plain ? 1 : 0.4), location: 0),
                .init(color: look.arc[0], location: 0.14), .init(color: look.arc[1], location: 0.72),
                .init(color: look.arc[1], location: 0.94), .init(color: paint.bright(look.arc), location: 1),
            ])
            context.stroke(
                bundle, with: .linearGradient(light, startPoint: .zero, endPoint: CGPoint(x: today, y: 0)),
                style: paint.style(lit: true))
        }

        func drawOver(in context: inout GraphicsContext) {
            guard let first = look.starts.first else { return }
            var threads = Path()
            for (thread, start) in look.starts.enumerated() {
                threads.addPath(line(under(thread), place(start), today))
            }
            if paint.dark, !paint.plain {
                var glow = context
                glow.opacity = 0.7
                glow.addFilter(.blur(radius: LumenThreadPaint.glowBlur * 0.6))
                glow.stroke(
                    threads, with: .color(look.negative),
                    style: StrokeStyle(lineWidth: paint.glowWeight, lineCap: .round))
            }
            context.stroke(threads, with: .color(look.negative), style: paint.style(lit: true))
            context.stroke(
                line(base, place(first), today), with: .color(look.negative),
                style: StrokeStyle(lineWidth: paint.plain ? 2.5 : 1.5, lineCap: .round))
            var below = context
            below.clip(to: Path(CGRect(x: 0, y: base + 0.5, width: width, height: look.height - base)))
            below.stroke(
                curve, with: .color(look.negative.opacity(NativeChartStyle.outlineOpacity)),
                style: StrokeStyle(lineWidth: paint.plain ? 2 : 1, lineJoin: .round))
        }

        func drawRuns(time: Double, over: Bool, in context: inout GraphicsContext) {
            guard width > 0, today > 0 else { return }
            let deep = look.arc[1].mix(with: paint.ink, by: 0.4)
            for thread in 0..<look.lit {
                let level = level(thread)
                paint.run(run(thread, from: 0, time: time), color: deep, in: &context) { line(level, $0, $1) }
            }
            guard over else { return }
            let shade = look.negative.mix(with: paint.ink, by: 0.5)
            for (thread, start) in look.starts.enumerated() {
                let level = under(thread)
                paint.run(run(thread, from: place(start), time: time), color: shade, in: &context) {
                    line(level, $0, $1)
                }
            }
        }

        private func run(_ thread: Int, from first: CGFloat, time: Double) -> LumenThreadRun {
            let turn = LumenHeroThreads.turn(seed: LumenHeroThreads.seed(thread), time: time)
            return LumenThreadRun(head: LumenHeroThreads.head(turn: turn), track: 0...today, first: first, last: today)
        }
    }
#endif
