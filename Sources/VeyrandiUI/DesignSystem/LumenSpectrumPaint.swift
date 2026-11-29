#if os(iOS)
    import SwiftUI

    struct LumenSpectrumVector: VectorArithmetic, Sendable {
        var values: [Double]

        static var zero: Self { .init(values: []) }

        var magnitudeSquared: Double { values.reduce(0) { $0 + $1 * $1 } }

        static func + (left: Self, right: Self) -> Self { combine(left, right, +) }

        static func - (left: Self, right: Self) -> Self { combine(left, right, -) }

        mutating func scale(by factor: Double) {
            for index in values.indices { values[index] *= factor }
        }

        private static func combine(_ left: Self, _ right: Self, _ change: (Double, Double) -> Double) -> Self {
            let count = max(left.values.count, right.values.count)
            return .init(
                values: (0..<count).map {
                    change($0 < left.values.count ? left.values[$0] : 0, $0 < right.values.count ? right.values[$0] : 0)
                })
        }
    }

    struct LumenSpectrumFigure: Sendable {
        static let points = LumenSpectrumLayout.steps + 2
        static let size = points * 2

        let layout: LumenSpectrumLayout
        let lines: [[CGPoint]]
        let tints: [Color]

        init(layout: LumenSpectrumLayout, vector: LumenSpectrumVector, colors: [Color]) {
            self.layout = layout
            let threads = layout.shown.isEmpty ? 0 : vector.values.count / Self.size
            lines = (0..<threads).map { thread in
                (0..<Self.points).map {
                    CGPoint(
                        x: vector.values[thread * Self.size + $0 * 2], y: vector.values[thread * Self.size + $0 * 2 + 1]
                    )
                }
            }
            tints = (0..<threads).map {
                let group = layout.group(of: $0)
                return group < colors.count ? colors[group] : .clear
            }
        }

        static func vector(layout: LumenSpectrumLayout) -> LumenSpectrumVector {
            guard !layout.shown.isEmpty else { return .zero }
            return .init(
                values: (0..<LumenHeroThreads.count).flatMap { thread in
                    layout.fan(thread).flatMap { [Double($0.x), Double($0.y)] }
                })
        }

        func path(_ thread: Int) -> Path {
            var path = Path()
            path.addLines(lines[thread])
            return path
        }

        func threads(_ group: Int, edge: Bool) -> Path {
            var path = Path()
            let first = layout.first(group)
            let last = first + layout.counts[group] - 1
            for thread in first...last where edge == (thread == first || thread == last) {
                path.addPath(self.path(thread))
            }
            return path
        }

        func body(_ group: Int) -> Path {
            let first = layout.first(group)
            var path = Path()
            guard layout.counts[group] > 1 else { return path }
            path.addLines(lines[first] + lines[first + layout.counts[group] - 1].reversed())
            path.closeSubpath()
            return path
        }

        func head(_ group: Int) -> CGRect {
            let side = LumenSpectrumLayout.head
            let first = layout.first(group)
            let (top, foot) = (lines[first].last ?? .zero, lines[first + layout.counts[group] - 1].last ?? .zero)
            return CGRect(x: top.x - side / 2, y: top.y - side / 2, width: side, height: foot.y - top.y + side)
        }

        func track(_ thread: Int) -> LumenSpectrumTrack {
            LumenSpectrumTrack(points: [layout.lead(thread)[0]] + lines[thread])
        }

        var leads: Path {
            var path = Path()
            for thread in 0..<LumenHeroThreads.count { path.addLines(layout.lead(thread)) }
            return path
        }

        var block: Path {
            let (top, foot) = (layout.level(0), layout.level(LumenHeroThreads.count - 1))
            var path = Path()
            path.addLines([
                CGPoint(x: 0, y: top), CGPoint(x: layout.face(top), y: top), CGPoint(x: layout.face(foot), y: foot),
                CGPoint(x: 0, y: foot),
            ])
            path.closeSubpath()
            return path
        }

        var prism: Path {
            let (top, foot) = (layout.top, layout.bottom)
            var path = Path()
            path.addLines([
                CGPoint(x: layout.enter(top), y: top), CGPoint(x: layout.enter(foot), y: foot),
                CGPoint(x: layout.face(foot), y: foot), CGPoint(x: layout.face(top), y: top),
            ])
            path.closeSubpath()
            return path
        }
    }

    struct LumenSpectrumPaint: Sendable {
        static let body = 0.24
        static let inner = (start: 0.3, end: 0.65)
        static let edge = (start: 0.55, end: 1.0)

        let figure: LumenSpectrumFigure
        let kit: LumenThreadPaint
        let state: LumenSpectrumState
        let focus: Int?
        let settled: Bool

        private var layout: LumenSpectrumLayout { figure.layout }
        private var lit: Bool { state == .shares && !figure.lines.isEmpty }
        private var lead: Double { lit ? (kit.dark ? 0.56 : 0.35) : kit.dim }

        private func strength(_ group: Int) -> Double {
            focus == nil || focus == group ? 1 : (kit.plain ? 0.45 : 0.3)
        }

        private func shading(_ group: Int, _ range: (start: Double, end: Double)) -> GraphicsContext.Shading {
            let color = figure.tints[layout.first(group)]
            let scale = strength(group)
            return .linearGradient(
                Gradient(colors: [color.opacity(range.start * scale), color.opacity(range.end * scale)]),
                startPoint: CGPoint(x: layout.face(layout.center(group)), y: 0),
                endPoint: CGPoint(x: layout.finish, y: 0))
        }

        func drawGlow(in context: inout GraphicsContext) {
            guard lit, kit.dark, !kit.plain else { return }
            context.addFilter(.blur(radius: LumenThreadPaint.glowBlur))
            for group in layout.shown {
                var threads = figure.threads(group, edge: true)
                threads.addPath(figure.threads(group, edge: false))
                context.stroke(
                    threads, with: .color(figure.tints[layout.first(group)].opacity(0.3 * strength(group))),
                    style: StrokeStyle(lineWidth: kit.glowWeight, lineCap: .round, lineJoin: .round))
            }
        }

        func drawThreads(in context: inout GraphicsContext) {
            drawLead(in: &context)
            drawPrism(in: &context)
            guard !figure.lines.isEmpty else { return }
            for group in layout.shown {
                guard lit else {
                    for edge in [true, false] {
                        context.stroke(
                            figure.threads(group, edge: edge), with: .color(kit.ink.opacity(kit.dim)),
                            style: kit.style())
                    }
                    continue
                }
                drawGroup(group, in: &context)
            }
            drawFringe(in: &context)
        }

        private func drawLead(in context: inout GraphicsContext) {
            let across = CGPoint(x: layout.entry, y: 0)
            let fade = Gradient(stops: [
                .init(color: kit.ink.opacity(0), location: 0), .init(color: kit.ink.opacity(lead), location: 0.6),
                .init(color: kit.ink.opacity(lead), location: 1),
            ])
            if lit, !kit.plain {
                let wash = Gradient(colors: [kit.ink.opacity(0), kit.ink.opacity(Self.body / 2)])
                context.fill(figure.block, with: .linearGradient(wash, startPoint: .zero, endPoint: across))
            }
            context.stroke(
                figure.leads, with: .linearGradient(fade, startPoint: .zero, endPoint: across),
                style: StrokeStyle(lineWidth: kit.weight(), dash: state == .incomplete ? NativeChartStyle.dash : []))
        }

        private func drawPrism(in context: inout GraphicsContext) {
            context.fill(figure.prism, with: .color(.white.opacity(kit.dark ? 0.1 : 0.4)))
            if kit.plain { context.stroke(figure.prism, with: .color(kit.ink), lineWidth: 2) }
        }

        private func drawGroup(_ group: Int, in context: inout GraphicsContext) {
            let color = figure.tints[layout.first(group)].opacity(strength(group))
            let head = Path(roundedRect: figure.head(group), cornerRadius: LumenSpectrumLayout.head / 2)
            if kit.plain {
                context.fill(figure.body(group), with: .color(color))
                context.stroke(figure.threads(group, edge: true), with: .color(color), style: kit.style())
                if focus == group {
                    context.stroke(figure.body(group), with: .color(kit.ink), lineWidth: 1)
                    context.stroke(head, with: .color(kit.ink), lineWidth: 1)
                }
            } else {
                context.fill(figure.body(group), with: .color(color.opacity(Self.body)))
                context.stroke(figure.threads(group, edge: false), with: shading(group, Self.inner), style: kit.style())
                context.stroke(figure.threads(group, edge: true), with: shading(group, Self.edge), style: kit.style())
            }
            if kit.dark, !kit.plain, strength(group) == 1 {
                var glow = context
                glow.addFilter(.shadow(color: color.opacity(0.7), radius: LumenSpectrumLayout.head))
                glow.fill(head, with: .color(color))
            } else {
                context.fill(head, with: .color(color))
            }
        }

        private func drawFringe(in context: inout GraphicsContext) {
            guard lit else { return }
            for group in layout.shown {
                let first = layout.first(group)
                let start = layout.level(first) - LumenSpectrumLayout.pitch / 2
                let end = layout.level(first + layout.counts[group] - 1) + LumenSpectrumLayout.pitch / 2
                var face = Path()
                face.addLines([CGPoint(x: layout.face(start), y: start), CGPoint(x: layout.face(end), y: end)])
                context.stroke(face, with: .color(figure.tints[first].opacity(strength(group))), lineWidth: 2)
            }
            guard !kit.plain else { return }
            var rim = Path()
            rim.addLines([
                CGPoint(x: layout.enter(layout.top), y: layout.top),
                CGPoint(x: layout.enter(layout.bottom), y: layout.bottom),
            ])
            context.stroke(rim, with: .color(.white.opacity(kit.dark ? 0.5 : 0.9)), lineWidth: 1)
        }
    }

    extension LumenSpectrumPaint {
        func drawLight(at time: Double, in context: inout GraphicsContext) {
            guard lit, settled, !kit.plain else { return }
            let turn =
                (time / LumenSpectrumLayout.cycle).truncatingRemainder(dividingBy: 1) / LumenSpectrumLayout.travel
            guard turn < 1 else { return }
            if kit.dark { drawFront(nil, turn: turn, in: &context) }
            for group in layout.shown where strength(group) == 1 { drawFront(group, turn: turn, in: &context) }
        }

        private func drawFront(_ group: Int?, turn: Double, in context: inout GraphicsContext) {
            let thread = group.map { layout.first($0) + layout.counts[$0] / 2 } ?? LumenHeroThreads.count / 2
            let track = figure.track(thread)
            let front = (turn * 1.25 - 0.1) * track.total
            let tail = front - 0.25 * track.total
            guard front > 0, tail < track.total else { return }
            let rise = min(max(turn / 0.125, 0), 1)
            let tint = group.map { figure.tints[layout.first($0)] } ?? .white
            let color = group != nil && kit.dark ? tint.mix(with: .white, by: 0.6) : tint
            let values: (body: Double, lines: Double) = group == nil ? (0.18, 0.6) : (0.3, 0.85)
            func light(_ value: Double) -> GraphicsContext.Shading {
                let shade = color.opacity(value * rise)
                let stops: [Gradient.Stop] = [
                    .init(color: shade.opacity(0), location: 0), .init(color: shade, location: 0.75),
                    .init(color: shade.opacity(0), location: 1),
                ]
                return .linearGradient(
                    Gradient(stops: stops), startPoint: track.place(tail), endPoint: track.place(front))
            }
            var lines = group.map { figure.threads($0, edge: true) } ?? figure.leads
            if let group { lines.addPath(figure.threads(group, edge: false)) }
            context.fill(group.map { figure.body($0) } ?? figure.block, with: light(values.body))
            context.stroke(lines, with: light(values.lines), style: kit.style())
        }
    }
#endif
