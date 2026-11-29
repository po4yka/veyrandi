#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct LumenLabFanTrack: Sendable {
        let points: [CGPoint]
        let lengths: [Double]
        let gate: Double

        init(layout: LumenLabFanLayout, thread: Int) {
            let lead = layout.lead(thread)
            let points = [lead[0]] + layout.fan(thread)
            var lengths = [0.0]
            for index in 1..<points.count {
                let (last, next) = (points[index - 1], points[index])
                lengths.append(lengths[index - 1] + hypot(next.x - last.x, next.y - last.y))
            }
            self.points = points
            self.lengths = lengths
            gate = lead[1].x
        }

        var total: Double { lengths[lengths.count - 1] }

        func place(_ length: Double) -> CGPoint {
            if length <= 0 { return CGPoint(x: length, y: points[0].y) }
            guard length < total, let next = lengths.firstIndex(where: { $0 >= length }), next > 0 else {
                let last = points[points.count - 1]
                return CGPoint(x: last.x + max(length - total, 0), y: last.y)
            }
            let span = lengths[next] - lengths[next - 1]
            let part = span > 0 ? (length - lengths[next - 1]) / span : 0
            let (last, end) = (points[next - 1], points[next])
            return CGPoint(x: last.x + (end.x - last.x) * part, y: last.y + (end.y - last.y) * part)
        }

        func piece(from start: Double, to end: Double) -> Path {
            var path = Path()
            path.move(to: place(start))
            for index in lengths.indices where lengths[index] > start && lengths[index] < end {
                path.addLine(to: points[index])
            }
            path.addLine(to: place(end))
            return path
        }
    }

    struct LumenLabFanShapes: Sendable {
        let threads: [Path]
        let bodies: [Path]
        let leads: Path
        let block: Path

        init(layout: LumenLabFanLayout) {
            var threads: [Path] = []
            var bodies: [Path] = []
            for group in layout.counts.indices {
                let first = layout.first(group)
                var lines = Path()
                for thread in first..<first + layout.counts[group] { lines.addPath(Self.line(layout.fan(thread))) }
                threads.append(lines)
                bodies.append(
                    layout.counts[group] > 1
                        ? Self.line(layout.fan(first) + layout.fan(first + layout.counts[group] - 1).reversed())
                        : Path())
            }
            var leads = Path()
            for thread in 0..<LumenLabThread.count { leads.addPath(Self.line(layout.lead(thread))) }
            let (top, foot) = (layout.level(0), layout.level(LumenLabThread.count - 1))
            (self.threads, self.bodies, self.leads) = (threads, bodies, leads)
            block = Self.line([
                CGPoint(x: 0, y: top), CGPoint(x: layout.face(top), y: top), CGPoint(x: layout.face(foot), y: foot),
                CGPoint(x: 0, y: foot),
            ])
        }

        static func line(_ points: [CGPoint]) -> Path {
            var path = Path()
            path.addLines(points)
            return path
        }
    }

    struct LumenLabFanPaint: Sendable {
        let layout: LumenLabFanLayout
        let tracks: [LumenLabFanTrack]
        let shapes: LumenLabFanShapes
        let colors: [Color]
        let frame: LumenLabFrame
        let selection: Int?
        let hidden: Bool
        var texture = LumenLabFanTexture.lines
        var options = LumenLabFanOptions()

        private var gain: Double { frame.dark ? 1 + options.band : 1 }
        private var lead: Double {
            hidden ? LumenLabThread.out : (frame.dark ? 0.8 : 0.5) * (texture == .lines ? 1 : 0.7)
        }

        private func strength(_ group: Int) -> Double {
            selection == nil || selection == group ? 1 : (frame.plain ? 0.45 : 0.3)
        }

        private static func line(_ points: [CGPoint]) -> Path { LumenLabFanShapes.line(points) }

        private func threads(_ group: Int, edge: Bool? = nil) -> Path {
            var path = Path()
            let first = layout.first(group)
            let last = first + layout.counts[group] - 1
            for thread in first...last where edge == nil || edge == (thread == first || thread == last) {
                path.addPath(Self.line(layout.fan(thread)))
            }
            return path
        }

        private func shading(_ group: Int, _ range: (start: Double, end: Double)) -> GraphicsContext.Shading {
            let color = colors[group]
            let scale = gain * strength(group)
            let start = layout.face(layout.center(group))
            var stops = [Gradient.Stop(color: color.opacity(min(range.start * scale, 1)), location: 0)]
            if !layout.form.hasPrism {
                stops = [
                    .init(color: frame.ink.opacity(lead), location: 0),
                    .init(
                        color: color.opacity(min(range.start * scale, 1)),
                        location: LumenLabFanLayout.zone / (layout.finish - start)),
                ]
            }
            stops.append(.init(color: color.opacity(min(range.end * scale, 1)), location: 1))
            return .linearGradient(
                Gradient(stops: stops), startPoint: CGPoint(x: start, y: 0), endPoint: CGPoint(x: layout.finish, y: 0))
        }

        func drawGlow(in context: inout GraphicsContext) {
            guard frame.dark, !frame.plain, !hidden else { return }
            context.addFilter(.blur(radius: 7))
            for group in layout.shown {
                context.stroke(
                    shapes.threads[group],
                    with: .color(
                        colors[group].opacity(
                            (texture == .lines ? 0.5 : 0.3) * (options.glowBand ? 2 : 1) * strength(group))),
                    style: StrokeStyle(lineWidth: frame.weight * 2.6, lineCap: .round, lineJoin: .round))
            }
        }

        func drawThreads(in context: inout GraphicsContext) {
            let fade = Gradient(stops: [
                .init(color: frame.ink.opacity(0), location: 0), .init(color: frame.ink.opacity(lead), location: 0.6),
                .init(color: frame.ink.opacity(lead), location: 1),
            ])
            let across = CGPoint(x: layout.entry, y: 0)
            if texture.body > 0 {
                let wash = Gradient(colors: [frame.ink.opacity(0), frame.ink.opacity(texture.body * 0.5)])
                context.fill(shapes.block, with: .linearGradient(wash, startPoint: .zero, endPoint: across))
            }
            context.stroke(
                shapes.leads, with: .linearGradient(fade, startPoint: .zero, endPoint: across),
                style: StrokeStyle(lineWidth: frame.weight))
            drawWedge(in: &context)
            let style = StrokeStyle(lineWidth: frame.weight, lineJoin: .round)
            guard !hidden else {
                guard options.hiddenFan else { return }
                for group in layout.shown {
                    context.stroke(
                        shapes.threads[group], with: .color(frame.ink.opacity(LumenLabThread.out)), style: style)
                }
                return
            }
            for group in layout.shown {
                context.fill(shapes.bodies[group], with: .color(colors[group].opacity(texture.body * strength(group))))
                context.stroke(threads(group, edge: false), with: shading(group, texture.inner), style: style)
                context.stroke(threads(group, edge: true), with: shading(group, texture.edge), style: style)
                drawHead(group, in: &context)
            }
            drawFringe(in: &context)
        }

        private func drawHead(_ group: Int, in context: inout GraphicsContext) {
            let side = LumenLabFanLayout.head
            let span = Double(layout.counts[group] - 1) * LumenLabFanLayout.pitch + side
            let head = Path(
                roundedRect: CGRect(
                    x: layout.finish - side, y: layout.target(group) - span / 2, width: side, height: span),
                cornerRadius: side / 2)
            let color = colors[group].opacity(strength(group))
            if frame.dark, !frame.plain, strength(group) == 1 {
                var glow = context
                glow.addFilter(.shadow(color: colors[group].opacity(0.7), radius: side))
                glow.fill(head, with: .color(color))
            } else {
                context.fill(head, with: .color(color))
            }
        }

        private func drawWedge(in context: inout GraphicsContext) {
            guard layout.form.hasPrism else { return }
            let (top, foot) = (layout.top, layout.bottom)
            var wedge = Self.line([
                CGPoint(x: layout.enter(top), y: top), CGPoint(x: layout.enter(foot), y: foot),
                CGPoint(x: layout.face(foot), y: foot), CGPoint(x: layout.face(top), y: top),
            ])
            wedge.closeSubpath()
            context.fill(wedge, with: .color(.white.opacity(frame.dark ? 0.1 : 0.4)))
            guard frame.plain else { return }
            frame.hairline(wedge, in: &context)
        }

        private func drawFringe(in context: inout GraphicsContext) {
            guard layout.form.hasPrism else { return }
            for group in layout.shown {
                let first = layout.first(group)
                let start = layout.level(first) - LumenLabFanLayout.pitch / 2
                let end = layout.level(first + layout.counts[group] - 1) + LumenLabFanLayout.pitch / 2
                let face = Self.line([
                    CGPoint(x: layout.face(start), y: start), CGPoint(x: layout.face(end), y: end),
                ])
                context.stroke(face, with: .color(colors[group].opacity(strength(group))), lineWidth: 2)
            }
            guard !frame.plain else { return }
            let rim = Self.line([
                CGPoint(x: layout.enter(layout.top), y: layout.top),
                CGPoint(x: layout.enter(layout.bottom), y: layout.bottom),
            ])
            context.stroke(rim, with: .color(.white.opacity(frame.dark ? 0.5 : 0.9)), lineWidth: 1)
        }

    }

    extension LumenLabFanPaint {
        func drawRuns(in context: inout GraphicsContext) {
            guard !hidden else { return }
            guard texture == .lines || options.threadLights else { return drawFronts(in: &context) }
            for (thread, track) in tracks.enumerated() {
                let group = layout.group(of: thread)
                guard strength(group) == 1,
                    let turn = frame.turn(seed: LumenLabFrame.seed(thread), speed: 1)
                else { continue }
                let front = (turn * 1.3 - 0.1) * track.total
                let tail = front - 0.22 * track.total
                let start = max(tail, frame.dark ? 0 : track.gate)
                let end = min(front, track.total)
                guard end - start > 3 else { continue }
                let rise = min(max(turn / 0.14, 0), 1)
                let span = (track.place(tail).x, track.place(front).x)
                if start < track.gate {
                    drawRun(
                        track.piece(from: start, to: min(end, track.gate)), .white.opacity(0.6 * rise), span,
                        in: &context)
                }
                if end > track.gate {
                    let shade =
                        frame.dark
                        ? colors[group].mix(with: .white, by: 0.55).opacity(0.9 * rise) : colors[group].opacity(rise)
                    drawRun(track.piece(from: max(start, track.gate), to: end), shade, span, in: &context)
                }
            }
        }

        private func drawFronts(in context: inout GraphicsContext) {
            guard let turn = frame.turn(seed: 0, speed: 1.3) else { return }
            if frame.dark { drawFront(nil, turn: turn, in: &context) }
            for group in layout.shown where strength(group) == 1 { drawFront(group, turn: turn, in: &context) }
        }

        private func drawFront(_ group: Int?, turn: Double, in context: inout GraphicsContext) {
            let track = tracks[group.map { layout.first($0) + layout.counts[$0] / 2 } ?? LumenLabThread.count / 2]
            let body = group.map { shapes.bodies[$0] } ?? shapes.block
            let lines = group.map { shapes.threads[$0] } ?? shapes.leads
            let color = group.map { frame.dark ? colors[$0].mix(with: .white, by: 0.6) : colors[$0] } ?? .white
            let values: (body: Double, lines: Double) = group == nil ? (0.18, 0.6) : (0.3, 0.85)
            let front = (turn / 0.8 * 1.25 - 0.1) * track.total
            let tail = front - 0.25 * track.total
            guard front > 0, tail < track.total else { return }
            let rise = min(max(turn / 0.1, 0), 1)
            let (start, end) = (track.place(tail), track.place(front))
            func light(_ value: Double) -> GraphicsContext.Shading {
                let shade = color.opacity(value * rise)
                let stops: [Gradient.Stop] = [
                    .init(color: shade.opacity(0), location: 0), .init(color: shade, location: 0.75),
                    .init(color: shade.opacity(0), location: 1),
                ]
                return .linearGradient(Gradient(stops: stops), startPoint: start, endPoint: end)
            }
            context.fill(body, with: light(values.body))
            context.stroke(
                lines, with: light(values.lines), style: StrokeStyle(lineWidth: frame.weight, lineJoin: .round))
        }

        private func drawRun(
            _ path: Path, _ shade: Color, _ span: (CGFloat, CGFloat), in context: inout GraphicsContext
        ) {
            let light = Gradient(stops: [
                .init(color: shade.opacity(0), location: 0), .init(color: shade, location: 0.8),
                .init(color: shade.opacity(0), location: 1),
            ])
            context.stroke(
                path,
                with: .linearGradient(
                    light, startPoint: CGPoint(x: span.0, y: 0), endPoint: CGPoint(x: span.1, y: 0)),
                style: StrokeStyle(lineWidth: frame.weight + 0.8, lineCap: .butt, lineJoin: .round))
        }
    }
#endif
