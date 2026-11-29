#if os(iOS) && DEBUG
    import SwiftUI

    struct LumenLabHemPaint: Equatable, Sendable {
        let ink: Color
        let neutral: Color
        let tint: Color
        let rise: [Color]
        let fall: [Color]
        let dark: Bool
        let plain: Bool
        let line: CGFloat
        var scale: CGFloat = 3

        var weight: CGFloat { line + (plain ? 0.6 : 0) }
        var emits: Bool { dark && !plain }
        var guide: Color { ink.opacity(NativeChartStyle.guideOpacity) }
        var track: Color { ink.opacity(plain ? 0.3 : NativeChartStyle.trackOpacity(dark ? .dark : .light)) }
        var owed: Color { ink.opacity(plain ? 0.6 : dark ? 0.42 : 0.52) }

        func arc(_ value: Double) -> [Color] { value < 0 ? fall : rise }
    }

    enum LumenLabHemPart: Sendable {
        case sheet
        case hot
        case line
    }

    struct LumenLabHemScene: Equatable, Sendable {
        let plan: LumenLabHemPlan
        let paint: LumenLabHemPaint
        var first = 0
        var from: Int?
        var part = 1.0

        var moving: Bool { from != nil && part < 1 }

        var speed: Double {
            let range = plan.snapshots.indices.filter { $0 >= first && !plan.missing.contains($0) }
            return LumenLabHem.speed(range.map { plan.snapshots[$0].net })
        }

        func layout(_ size: CGSize) -> LumenLabHemLayout {
            var layout = LumenLabHemLayout(
                snapshots: plan.snapshots.enumerated().map { plan.missing.contains($0.offset) ? nil : $0.element },
                width: size.width, height: size.height, scale: paint.scale, first: first)
            if let from, part < 1 {
                var old = layout
                old.first = from
                layout.held = old.rest.mixed(with: layout.rest, by: part)
            }
            return layout
        }

        func draw(_ part: LumenLabHemPart, in context: inout GraphicsContext, size: CGSize) {
            guard size.width > 0 else { return }
            let layout = layout(size)
            switch part {
            case .sheet where plan.hidden: drawTracks(layout, in: &context)
            case .sheet: drawSheet(layout, in: &context)
            case .hot where !plan.hidden: drawHot(layout, in: &context)
            case .hot: break
            case .line: drawLine(layout, in: &context)
            }
        }

        private func rule(_ place: Double, _ from: Double, _ end: Double) -> Path {
            var path = Path()
            path.move(to: CGPoint(x: place, y: from))
            path.addLine(to: CGPoint(x: place, y: end))
            return path
        }

        private func drawTracks(_ layout: LumenLabHemLayout, in context: inout GraphicsContext) {
            var tracks = Path()
            for thread in layout.threads {
                tracks.addPath(rule(thread.place, LumenLabHemLayout.pad, layout.height - LumenLabHemLayout.pad))
            }
            context.stroke(
                tracks, with: .color(paint.track), lineWidth: min(paint.weight - 0.4, layout.step * 0.55))
        }

        private func drawSheet(_ layout: LumenLabHemLayout, in context: inout GraphicsContext) {
            let threads = layout.threads
            if paint.emits { drawGlow(threads, layout, in: &context) }
            for thread in threads { drawThread(thread, layout, hot: false, in: &context) }
            var above = Path()
            var under = Path()
            for (index, snapshot) in layout.complete {
                let place = layout.place(index)
                if let part = layout.up(snapshot) {
                    above.addPath(rule(place, layout.level(part.lowerBound), layout.level(part.upperBound)))
                }
                if let part = layout.down(snapshot) {
                    under.addPath(rule(place, layout.level(part.upperBound), layout.level(part.lowerBound)))
                }
            }
            let width = layout.thin && !paint.plain ? NativeChartStyle.ruleWidth : paint.weight
            context.stroke(above, with: .color(paint.owed), style: StrokeStyle(lineWidth: width, lineCap: .round))
            context.stroke(
                under, with: .color(paint.owed),
                style: StrokeStyle(lineWidth: width, lineCap: paint.plain ? .square : .round))
            var gaps = Path()
            for index in layout.snapshots.indices where layout.snapshots[index] == nil {
                gaps.addPath(rule(layout.place(index), LumenLabHemLayout.pad, layout.height - LumenLabHemLayout.pad))
            }
            context.stroke(
                gaps, with: .color(paint.guide), style: StrokeStyle(lineWidth: 1, dash: NativeChartStyle.dash))
        }

        private func drawGlow(
            _ threads: [LumenLabHemThread], _ layout: LumenLabHemLayout, in context: inout GraphicsContext
        ) {
            var glow = context
            glow.addFilter(.blur(radius: 7))
            for rising in [true, false] {
                var light = Path()
                for thread in threads where (thread.value >= 0) == rising {
                    let tip = layout.level(thread.value)
                    light.addPath(rule(thread.place, tip + (layout.zero - tip) * 0.5, tip))
                }
                let arc = rising ? paint.rise : paint.fall
                glow.stroke(light, with: .color(arc[1].opacity(0.34)), lineWidth: paint.weight * 2.6)
            }
        }

        private func drawThread(
            _ thread: LumenLabHemThread, _ layout: LumenLabHemLayout, hot: Bool, in context: inout GraphicsContext
        ) {
            let foot = CGPoint(x: thread.place, y: layout.zero)
            let tip = CGPoint(x: thread.place, y: layout.level(thread.value))
            guard abs(tip.y - foot.y) > 0.5 else { return }
            let arc = paint.arc(thread.value)
            let fold = paint.plain ? max(thread.fold, 0.6) : paint.dark ? thread.fold : 0.4 + 0.6 * thread.fold
            let bright = paint.emits ? Color.white.mix(with: arc[1], by: 0.25) : arc[1]
            let light: Gradient
            if hot {
                let shade = (paint.emits ? Color.white : arc[1]).opacity(max(fold, 0.75))
                light = Gradient(stops: [
                    .init(color: shade.opacity(0), location: 0.15), .init(color: shade, location: 1),
                ])
            } else {
                light = Gradient(stops: [
                    .init(color: arc[0].opacity(fold * (paint.plain ? 0.7 : 0.6)), location: 0),
                    .init(color: arc[1].opacity(fold), location: 0.78), .init(color: bright.opacity(fold), location: 1),
                ])
            }
            let fine = min(paint.weight - 0.4, layout.step * 0.55)
            let width =
                (thread.ray == nil ? fine : min(paint.weight, layout.step * 0.9)) + (hot ? (paint.dark ? 1 : 1.2) : 0)
            context.stroke(
                rule(thread.place, foot.y, tip.y), with: .linearGradient(light, startPoint: foot, endPoint: tip),
                lineWidth: width)
        }

        private func drawHot(_ layout: LumenLabHemLayout, in context: inout GraphicsContext) {
            for thread in layout.threads { drawThread(thread, layout, hot: true, in: &context) }
            guard paint.emits, let head = head(layout) else { return }
            var glow = context
            glow.addFilter(.blur(radius: NativeChartStyle.endDotDiameter))
            let side = NativeChartStyle.endDotDiameter * 2.4
            glow.fill(
                Path(ellipseIn: CGRect(x: head.x - side / 2, y: head.y - side / 2, width: side, height: side)),
                with: .color(paint.tint))
        }

        private func head(_ layout: LumenLabHemLayout) -> CGPoint? {
            layout.complete.last.map { CGPoint(x: layout.place($0.index), y: layout.level($0.snapshot.net)) }
        }

        private func drawLine(_ layout: LumenLabHemLayout, in context: inout GraphicsContext) {
            let base = plan.hidden ? layout.height - LumenLabHemLayout.pad : layout.zero
            var zero = Path()
            zero.move(to: CGPoint(x: 0, y: base))
            zero.addLine(to: CGPoint(x: layout.width, y: base))
            context.stroke(zero, with: .color(paint.guide), lineWidth: paint.plain ? 2 : 1)
            guard !plan.hidden, let head = head(layout) else { return }
            drawSelection(layout, in: &context)
            let runs = layout.runs
            for (order, run) in runs.enumerated() {
                let points = run.map { CGPoint(x: layout.place($0), y: layout.level(layout.snapshots[$0]?.net ?? 0)) }
                let current = order == runs.count - 1 && points.count > 1
                var earlier = Path()
                earlier.addLines(current ? Array(points.dropLast()) : points)
                context.stroke(
                    earlier, with: .color(paint.neutral),
                    style: StrokeStyle(
                        lineWidth: NativeChartStyle.earlierLineWidth + (paint.plain ? 1 : 0), lineCap: .round,
                        lineJoin: .round))
                guard current else { continue }
                var last = Path()
                last.addLines(Array(points.suffix(2)))
                context.stroke(
                    last, with: .color(paint.tint),
                    style: StrokeStyle(
                        lineWidth: NativeChartStyle.currentLineWidth + (paint.plain ? 0.5 : 0), lineCap: .round))
            }
            let side = NativeChartStyle.endDotDiameter
            let dot = Path(ellipseIn: CGRect(x: head.x - side / 2, y: head.y - side / 2, width: side, height: side))
            if paint.emits {
                var glow = context
                glow.addFilter(.shadow(color: paint.tint.opacity(0.7), radius: side))
                glow.fill(dot, with: .color(paint.tint))
            } else {
                context.fill(dot, with: .color(paint.tint))
            }
        }

        private func drawSelection(_ layout: LumenLabHemLayout, in context: inout GraphicsContext) {
            guard let index = plan.selection, layout.snapshots.indices.contains(index),
                let snapshot = layout.snapshots[index]
            else { return }
            let place = layout.place(index)
            let style = StrokeStyle(lineWidth: paint.weight + 0.6, lineCap: .round)
            var owed = Path()
            if let part = layout.up(snapshot) {
                owed.addPath(rule(place, layout.level(part.lowerBound), layout.level(part.upperBound)))
            }
            if let part = layout.down(snapshot) {
                owed.addPath(rule(place, layout.level(part.upperBound), layout.level(part.lowerBound)))
            }
            context.stroke(owed, with: .color(paint.ink.opacity(0.6)), style: style)
            let period = NativeChartValueMarker.guideDash.reduce(0, +)
            context.stroke(
                rule(place, layout.level(snapshot.net), layout.zero), with: .color(paint.arc(snapshot.net)[1]),
                style: StrokeStyle(lineWidth: max(paint.weight + 0.6, 2), lineCap: .round, dash: [0.01, period]))
        }
    }
#endif
