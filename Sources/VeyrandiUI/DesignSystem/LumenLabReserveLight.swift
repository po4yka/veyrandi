#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension EnvironmentValues {
        @Entry var lumenLabReserveBand = LumenLabReserveBand.chosen
    }

    struct LumenLabReserveLook: Equatable, Sendable {
        let plan: LumenLabReservePlan
        let variant: LumenLabReserveVariant
        let flow: Bool
        let ends: [Double?]
        let starts: [Double]
        let ink: Color
        let neutral: Color
        let tint: Color
        let negative: Color
        let arc: [Color]
        let kinds: [Color]
        let dark: Bool
        let plain: Bool
        let line: CGFloat

        var pitch: CGFloat { min(max(4, line * 2.86), 6) }
        var below: CGFloat {
            let reserve = plan.reserve
            let waits = shows && plan.plannedDay.map { $0 >= reserve.elapsed } == true
            let planned = waits ? reserve.depth(reserve.total + plan.planned) - Double(LumenLabThread.count) : 0
            let most = max(Double(starts.count), planned)
            return most > 0 ? CGFloat(most.rounded(.up)) + 1 : 0
        }
        var height: CGFloat {
            LumenLabReserveScene.pad * 2 + pitch * (CGFloat(LumenLabThread.count) + below)
        }
        var shows: Bool { plan.reserve.hasData && !plan.hidden && !plan.incomplete }
        var lit: Int { shows ? plan.reserve.lit(spent: plan.reserve.total) : 0 }
        var over: Bool { shows && plan.reserve.total > plan.reserve.limit }
        var runs: Bool { lit > 0 || over }
        var fraction: CGFloat { CGFloat(plan.reserve.elapsed) / CGFloat(max(plan.reserve.days, 1)) }

        func scene(width: CGFloat, time: Double? = nil) -> LumenLabReserveScene {
            LumenLabReserveScene(
                look: self,
                frame: LumenLabFrame(
                    ink: ink, neutral: neutral, tint: tint, positive: tint, negative: negative, dark: dark,
                    plain: plain, line: line, time: time, tilt: nil), width: width)
        }
    }

    struct LumenLabReserveScene: Sendable {
        static let pad: CGFloat = 6
        static let tail: CGFloat = 36
        static let rest = 0.4
        static let stub: CGFloat = 14
        static let carry = 0.72
        static let gap: CGFloat = 4
        static let lift: CGFloat = 1.2

        let look: LumenLabReserveLook
        let frame: LumenLabFrame
        let width: CGFloat

        private var reserve: LumenLabReserve { look.plan.reserve }
        private var pitch: CGFloat { look.pitch }
        private var top: CGFloat { Self.pad }
        private var base: CGFloat { top + pitch * CGFloat(LumenLabThread.count) }
        private var today: CGFloat { place(Double(reserve.elapsed)) }
        private var bright: Color { look.dark ? .white : look.arc[1] }
        private var bead: CGFloat { min(frame.weight * 2, pitch * 0.82) }

        var zone: CGRect {
            guard look.over, let day = reserve.crossing else { return .zero }
            let start = place(Double(day))
            return CGRect(x: start - 10, y: base - 2, width: today - start + 20, height: look.height - base + 2)
        }

        private func level(_ thread: Int) -> CGFloat { base - pitch * (CGFloat(thread) + 0.5) }
        private func place(_ day: Double) -> CGFloat { width * CGFloat(day) / CGFloat(max(reserve.days, 1)) }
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

        private func dot(_ point: CGPoint, _ side: CGFloat) -> CGRect {
            CGRect(x: point.x - side / 2, y: point.y - side / 2, width: side, height: side)
        }

        private var lit: Path {
            var path = Path()
            for thread in 0..<LumenLabThread.count {
                let stop = stop(thread)
                if stop > 0 { path.addPath(line(level(thread), 0, stop)) }
            }
            return path
        }

        private var curve: Path {
            let flow = LumenLabReserveFlow(spent: reserve.spent)
            let points = stride(from: 0.0, through: Double(reserve.elapsed), by: 0.25).map {
                CGPoint(x: place($0), y: depth(flow.amount(at: $0)))
            }
            var path = Path()
            path.addLines(points)
            return path
        }

        private var edge: Path {
            var path = Path()
            path.move(to: CGPoint(x: 0, y: top))
            for (day, amount) in reserve.spent.enumerated() {
                path.addLine(to: CGPoint(x: place(Double(day)), y: depth(amount)))
                path.addLine(to: CGPoint(x: place(Double(day + 1)), y: depth(amount)))
            }
            return path
        }

        private var light: Gradient {
            Gradient(stops: [
                .init(color: look.arc[0].opacity(look.plain ? 1 : 0.4), location: 0),
                .init(color: look.arc[0], location: 0.14), .init(color: look.arc[1], location: 0.72),
                .init(color: look.arc[1], location: 0.94), .init(color: bright, location: 1),
            ])
        }

        private var cord: StrokeStyle {
            StrokeStyle(lineWidth: frame.weight + 0.2, lineCap: .round, lineJoin: .round)
        }

        func drawStill(in context: inout GraphicsContext) {
            guard width > 0 else { return }
            let takers =
                look.variant.strata && look.shows
                ? LumenLabReserveSpend(reserve: reserve, parts: look.plan.parts).takers : []
            var tracks = Path()
            var carried = Path()
            for thread in 0..<LumenLabThread.count {
                let far = look.variant.wedge ? place(reserve.evenDay(thread)) : width
                let taken = !takers.isEmpty && takers[thread] != nil && !look.variant.wedge
                let start = taken ? today : stop(thread)
                guard far > start else { continue }
                if look.variant.carry, thread < look.lit {
                    if far > start + Self.gap { carried.addPath(line(level(thread), start + Self.gap, far)) }
                } else {
                    tracks.addPath(line(level(thread), start, far))
                }
            }
            frame.stroke(tracks, look.ink, base: LumenLabThread.out, width: width, in: &context)
            frame.stroke(carried, look.arc[1], base: look.plain ? 0.9 : Self.carry, width: width, in: &context)
            for thread in 0..<LumenLabThread.count where look.shows && look.ends[thread] != nil {
                if !takers.isEmpty, let taker = takers[thread], !look.kinds.isEmpty {
                    drawTrace(thread, color: look.kinds[taker % look.kinds.count], in: &context)
                } else if look.flow {
                    let part = today > 0 ? min(stop(thread) / today, 1) : 0
                    drawTrace(thread, color: look.arc[0].mix(with: look.arc[1], by: part), in: &context)
                }
            }
            let bundle = lit
            if !bundle.isEmpty {
                let across = CGPoint(x: today, y: 0)
                if look.dark, !look.plain {
                    var glow = context
                    glow.opacity = 0.55
                    glow.addFilter(.blur(radius: 7))
                    let halo = Gradient(stops: [
                        .init(color: look.arc[1].opacity(0), location: 0.15), .init(color: look.arc[1], location: 0.9),
                    ])
                    glow.stroke(
                        bundle, with: .linearGradient(halo, startPoint: .zero, endPoint: across),
                        style: StrokeStyle(lineWidth: frame.weight * 2.4, lineCap: .round))
                }
                context.stroke(bundle, with: .linearGradient(light, startPoint: .zero, endPoint: across), style: cord)
            }
            drawGuides(in: &context)
            drawFront(in: &context)
            drawSelection(in: &context)
        }

        func drawLit(in context: inout GraphicsContext) {
            context.stroke(lit, with: .color(.black), style: cord)
        }

        private func drawTrace(_ thread: Int, color: Color, in context: inout GraphicsContext) {
            let start = stop(thread)
            let fades = look.variant.wedge || !look.variant.strata
            let length = look.variant.strata ? Self.tail : Self.tail / 2
            let end = fades ? min(start + length, today) : today
            guard end > start else { return }
            let rest = fades ? 0 : (look.plain ? 0.8 : Self.rest)
            let level = level(thread)
            var path = Path()
            path.move(to: CGPoint(x: start, y: level))
            if look.flow, fades {
                let lift = pitch * Self.lift * (end - start) / length
                path.addQuadCurve(
                    to: CGPoint(x: end, y: level - lift), control: CGPoint(x: (start + end) / 2, y: level))
            } else {
                path.addLine(to: CGPoint(x: end, y: level))
            }
            context.stroke(
                path,
                with: .linearGradient(
                    Gradient(colors: [color.opacity(0.95), color.opacity(rest)]),
                    startPoint: CGPoint(x: start, y: 0), endPoint: CGPoint(x: start + length, y: 0)),
                style: StrokeStyle(lineWidth: frame.weight, lineCap: .butt))
        }
    }

    extension LumenLabReserveScene {
        private func drawGuides(in context: inout GraphicsContext) {
            frame.hairline(line(base, 0, width), in: &context)
            guard reserve.hasData, !look.plan.hidden else { return }
            let quiet = look.flow && !look.plan.incomplete
            var above = context
            above.clip(to: Path(CGRect(x: 0, y: 0, width: width, height: base + 0.5)))
            above.stroke(
                look.flow ? curve : edge,
                with: .color(
                    look.ink.opacity(quiet ? NativeChartStyle.guideOpacity : NativeChartStyle.outlineOpacity)),
                style: StrokeStyle(
                    lineWidth: look.plain ? 2 : 1, lineJoin: .round,
                    dash: look.plan.incomplete ? NativeChartStyle.dash : []))
            guard look.shows else { return }
            if !look.flow {
                var marker = Path()
                marker.move(to: CGPoint(x: today, y: 1))
                marker.addLine(to: CGPoint(x: today, y: top - 1))
                frame.hairline(marker, in: &context)
            }
            if !look.flow || !look.variant.wedge { drawPace(in: &context) }
            if let day = look.plan.plannedDay, day >= reserve.elapsed {
                let (step, next) = (place(Double(day)), place(Double(day + 1)))
                let (now, then) = (depth(reserve.total), depth(reserve.total + look.plan.planned))
                var planned = Path()
                planned.move(to: CGPoint(x: today, y: now))
                planned.addLine(to: CGPoint(x: step, y: now))
                if look.flow {
                    let middle = (step + next) / 2
                    planned.addCurve(
                        to: CGPoint(x: next, y: then), control1: CGPoint(x: middle, y: now),
                        control2: CGPoint(x: middle, y: then))
                } else {
                    planned.addLine(to: CGPoint(x: step, y: then))
                }
                planned.addLine(to: CGPoint(x: width, y: then))
                frame.hairline(planned, in: &context, dash: NativeChartStyle.dash)
            }
        }

        private func drawPace(in context: inout GraphicsContext) {
            let even = depth(reserve.even)
            let span = width - today
            guard span > 4 else { return }
            let part = min(Self.stub / span, 1)
            let turn = CGPoint(x: today + span * part, y: even + (base - even) * part)
            var stub = Path()
            stub.move(to: CGPoint(x: today, y: even))
            stub.addLine(to: turn)
            context.stroke(
                stub, with: .color(look.ink.opacity(NativeChartStyle.outlineOpacity)),
                style: StrokeStyle(lineWidth: look.plain ? 2.5 : 1.5, lineCap: .round))
            guard !look.variant.wedge else { return }
            var pace = Path()
            pace.move(to: turn)
            pace.addLine(to: CGPoint(x: width, y: base))
            frame.hairline(pace, in: &context)
        }

        private func drawFront(in context: inout GraphicsContext) {
            guard look.lit > 0, !look.flow else { return }
            var beads = Path()
            for thread in 0..<look.lit {
                beads.addEllipse(in: dot(CGPoint(x: today, y: level(thread)), bead))
            }
            if look.dark, !look.plain {
                var glow = context
                glow.addFilter(.shadow(color: look.arc[1].opacity(0.8), radius: bead * 2))
                glow.fill(beads, with: .color(bright))
            } else {
                context.fill(beads, with: .color(bright))
            }
        }

        private func drawSelection(in context: inout GraphicsContext) {
            guard let day = look.plan.cut, reserve.spent.indices.contains(day) else { return }
            dim(after: day, in: &context)
            let point = CGPoint(x: place(Double(day) + (look.flow ? 1 : 0.5)), y: depth(reserve.spent[day]))
            context.fill(
                Path(ellipseIn: dot(point, NativeChartStyle.markDiameter + (look.plain ? 1 : 0))),
                with: .color(look.ink))
        }

        private func dim(after day: Int, in context: inout GraphicsContext) {
            let slot = place(Double(day) + 1)
            var cut = context
            cut.blendMode = .destinationOut
            cut.fill(
                Path(CGRect(x: slot, y: 0, width: max(width - slot, 0), height: look.height)),
                with: .color(.black.opacity(look.plain ? 0.55 : 0.7)))
        }

        func drawOver(in context: inout GraphicsContext) {
            guard look.over, let first = look.starts.first else { return }
            var threads = Path()
            var beads = Path()
            for (thread, start) in look.starts.enumerated() {
                let level = base + pitch * (CGFloat(thread) + 0.5)
                threads.addPath(line(level, place(start), today))
                beads.addEllipse(in: dot(CGPoint(x: today, y: level), bead))
            }
            let color = look.negative
            if look.dark, !look.plain {
                var glow = context
                glow.opacity = 0.7
                glow.addFilter(.blur(radius: 5))
                glow.stroke(
                    threads, with: .color(color), style: StrokeStyle(lineWidth: frame.weight * 2.6, lineCap: .round))
            }
            context.stroke(
                threads, with: .color(color), style: StrokeStyle(lineWidth: frame.weight + 0.4, lineCap: .round))
            context.stroke(
                line(base, place(first), today), with: .color(color),
                style: StrokeStyle(lineWidth: look.plain ? 2.5 : 1.5, lineCap: .round))
            var below = context
            below.clip(to: Path(CGRect(x: 0, y: base + 0.5, width: width, height: look.height - base)))
            below.stroke(
                look.flow ? curve : edge, with: .color(color.opacity(NativeChartStyle.outlineOpacity)),
                style: StrokeStyle(lineWidth: look.plain ? 2 : 1, lineJoin: .round))
            if !look.flow { context.fill(beads, with: .color(color)) }
            if let day = look.plan.cut, reserve.spent.indices.contains(day) { dim(after: day, in: &context) }
        }

        func drawRuns(in context: inout GraphicsContext) {
            guard width > 0, look.runs else { return }
            if let day = look.plan.cut {
                context.clip(to: Path(CGRect(x: 0, y: 0, width: place(Double(day) + 1), height: look.height)))
            }
            let color = look.arc[1].mix(with: look.ink, by: 0.4)
            let speed = LumenLabThread.speed(pace: reserve.pace)
            for thread in 0..<look.lit {
                guard let turn = frame.turn(seed: LumenLabFrame.seed(thread), speed: speed) else { return }
                let level = level(thread)
                frame.run({ line(level, $0, $1) }, along: 0...today, turn: turn, color: color, in: &context)
            }
            guard look.over else { return }
            let shade = look.dark ? Color.white.opacity(0.7) : look.negative.mix(with: look.ink, by: 0.5)
            for (thread, day) in look.starts.enumerated() {
                guard let turn = frame.turn(seed: LumenLabFrame.seed(thread), speed: speed),
                    let span = LumenLabReserveRun.span(turn: turn, start: place(day), end: today)
                else { continue }
                let (start, end) = (CGFloat(span.lowerBound), CGFloat(span.upperBound))
                let light = Gradient(colors: [shade.opacity(0), shade])
                context.stroke(
                    line(base + pitch * (CGFloat(thread) + 0.5), start, end),
                    with: .linearGradient(
                        light, startPoint: CGPoint(x: start, y: 0), endPoint: CGPoint(x: end, y: 0)),
                    style: StrokeStyle(lineWidth: frame.weight + 1.1, lineCap: .butt))
            }
        }
    }
#endif
