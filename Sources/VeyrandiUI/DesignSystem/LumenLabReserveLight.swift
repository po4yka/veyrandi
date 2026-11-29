#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension EnvironmentValues {
        @Entry var lumenLabReserveBand = LumenLabBand.limit
    }

    struct LumenLabReserveLook: Equatable, Sendable {
        let plan: LumenLabReservePlan
        let variant: LumenLabReserveVariant
        let ink: Color
        let neutral: Color
        let tint: Color
        let negative: Color
        let arc: [Color]
        let kinds: [Color]
        let dark: Bool
        let plain: Bool
        let line: CGFloat

        var pitch: CGFloat { max(3, line * 2.1) }
        var height: CGFloat {
            LumenLabReserveScene.pad * 2 + pitch * CGFloat(LumenLabThread.count + LumenLabReserve.overLimit + 1)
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
        static let carry = 0.45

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
            return reserve.outDay(thread).map { place(Double($0)) } ?? today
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
                    carried.addPath(line(level(thread), start, far))
                } else {
                    tracks.addPath(line(level(thread), start, far))
                }
            }
            frame.stroke(tracks, look.ink, base: LumenLabThread.out, width: width, in: &context)
            frame.stroke(carried, look.arc[1], base: look.plain ? 0.8 : Self.carry, width: width, in: &context)
            for (thread, taker) in takers.enumerated() {
                if let taker, !look.kinds.isEmpty {
                    drawTrace(thread, color: look.kinds[taker % look.kinds.count], in: &context)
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
            let end = look.variant.wedge ? min(start + Self.tail, today) : today
            guard end > start else { return }
            let rest = look.variant.wedge ? 0 : (look.plain ? 0.8 : Self.rest)
            context.stroke(
                line(level(thread), start, end),
                with: .linearGradient(
                    Gradient(colors: [color.opacity(0.95), color.opacity(rest)]),
                    startPoint: CGPoint(x: start, y: 0), endPoint: CGPoint(x: start + Self.tail, y: 0)),
                style: StrokeStyle(lineWidth: frame.weight, lineCap: .butt))
        }

    }

    extension LumenLabReserveScene {
        private func drawGuides(in context: inout GraphicsContext) {
            frame.hairline(line(base, 0, width), in: &context)
            guard reserve.hasData, !look.plan.hidden else { return }
            var above = context
            above.clip(to: Path(CGRect(x: 0, y: 0, width: width, height: base + 0.5)))
            above.stroke(
                edge, with: .color(look.ink.opacity(NativeChartStyle.outlineOpacity)),
                style: StrokeStyle(
                    lineWidth: look.plain ? 2 : 1, lineJoin: .round,
                    dash: look.plan.incomplete ? NativeChartStyle.dash : []))
            guard look.shows else { return }
            var marker = Path()
            marker.move(to: CGPoint(x: today, y: 1))
            marker.addLine(to: CGPoint(x: today, y: top - 1))
            frame.hairline(marker, in: &context)
            drawPace(in: &context)
            if let day = look.plan.plannedDay, day >= reserve.elapsed {
                let step = place(Double(day))
                let (now, then) = (depth(reserve.total), depth(reserve.total + look.plan.planned))
                var planned = Path()
                planned.move(to: CGPoint(x: today, y: now))
                planned.addLine(to: CGPoint(x: step, y: now))
                planned.addLine(to: CGPoint(x: step, y: then))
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
            guard look.lit > 0 else { return }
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
            let point = CGPoint(x: place(Double(day) + 0.5), y: depth(reserve.spent[day]))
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
            guard look.over, let first = reserve.crossing else { return }
            var threads = Path()
            var beads = Path()
            for thread in 0..<reserve.overs(spent: reserve.total) {
                guard let day = reserve.oversDay(thread) else { break }
                let level = base + pitch * (CGFloat(thread) + 0.5)
                threads.addPath(line(level, place(Double(day)), today))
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
                line(base, place(Double(first)), today), with: .color(color),
                style: StrokeStyle(lineWidth: look.plain ? 2.5 : 1.5, lineCap: .round))
            var below = context
            below.clip(to: Path(CGRect(x: 0, y: base + 0.5, width: width, height: look.height - base)))
            below.stroke(
                edge, with: .color(color.opacity(NativeChartStyle.outlineOpacity)),
                style: StrokeStyle(lineWidth: look.plain ? 2 : 1, lineJoin: .round))
            context.fill(beads, with: .color(color))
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
            for thread in 0..<reserve.overs(spent: reserve.total) {
                guard let day = reserve.oversDay(thread),
                    let turn = frame.turn(seed: LumenLabFrame.seed(thread), speed: speed),
                    let span = LumenLabReserveRun.span(turn: turn, start: place(Double(day)), end: today)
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

    struct LumenLabReserveLightMark: View {
        let plan: LumenLabReservePlan
        let variant: LumenLabReserveVariant
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.layoutDirection) private var direction
        @Environment(\.nativePalette) private var palette
        @ScaledMetric(relativeTo: .body) private var line: CGFloat = 1.4

        private var look: LumenLabReserveLook {
            let colors = OverviewColors(palette: palette)
            let tint = Lumen.tint(palette)
            let kinds: [CategoryColor] = [.housing, .groceries, .eating, .transport]
            return LumenLabReserveLook(
                plan: plan, variant: variant, ink: colors.ink, neutral: colors.neutral, tint: tint,
                negative: Lumen.overspend, arc: plan.mood.lumen.arc(tint: tint),
                kinds: kinds.map { OverviewColors.category($0) }, dark: colorScheme == .dark,
                plain: contrast == .increased, line: min(line, 2.6))
        }

        var body: some View {
            let look = look
            ZStack(alignment: .topLeading) {
                Canvas { context, size in
                    look.scene(width: size.width).drawStill(in: &context)
                }
                LumenLabReserveBandLayer(look: look)
                LumenLabReserveOverLayer(look: look)
                if look.runs {
                    LumenLabClock { time in
                        Canvas(rendersAsynchronously: true) { @Sendable [look] context, size in
                            look.scene(width: size.width, time: time).drawRuns(in: &context)
                        }
                    }
                }
            }
            .frame(height: look.height)
            .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
            .accessibilityHidden(true)
        }
    }

    private struct LumenLabReserveLitMask: View, Equatable {
        let look: LumenLabReserveLook

        var body: some View {
            Canvas { context, size in
                look.scene(width: size.width).drawLit(in: &context)
            }
        }
    }

    private struct LumenLabReserveBandLayer: View {
        let look: LumenLabReserveLook
        @Environment(\.lumenLabTilt) private var tilt
        @Environment(\.lumenLabBandWidth) private var bandWidth
        @Environment(\.lumenLabReserveBand) private var limit
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            if let tilt, !reduceMotion, !look.plain, look.lit > 0, look.plan.cut == nil {
                let color = look.dark ? Color.white : Lumen.page
                let stops = (0...24).map { step -> Gradient.Stop in
                    let place = Double(step) / 24
                    let cover = LumenLabReserveBand.cover(at: place, tilt: tilt, width: bandWidth, limit: limit)
                    return .init(color: color.opacity(cover), location: place)
                }
                LinearGradient(stops: stops, startPoint: .leading, endPoint: UnitPoint(x: look.fraction, y: 0.5))
                    .mask { LumenLabReserveLitMask(look: look).equatable() }
                    .allowsHitTesting(false)
            }
        }
    }

    private struct LumenLabReserveOverLayer: View {
        let look: LumenLabReserveLook

        var body: some View {
            GeometryReader { proxy in
                let scene = look.scene(width: proxy.size.width)
                let zone = scene.zone
                Canvas { context, _ in
                    context.translateBy(x: -zone.minX, y: -zone.minY)
                    scene.drawOver(in: &context)
                }
                .frame(width: zone.width, height: zone.height)
                .inkBleedOnFlip(status: look.over ? .over : .within, size: zone.size, afterSave: true)
                .offset(x: zone.minX, y: zone.minY)
            }
            .allowsHitTesting(false)
        }
    }
#endif
