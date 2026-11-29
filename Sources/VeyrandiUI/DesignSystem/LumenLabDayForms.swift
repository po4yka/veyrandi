#if os(iOS) && DEBUG
    import SwiftUI

    extension LumenLabDayPaint {
        func fringe(in context: inout GraphicsContext) {
            let level: CGFloat = 20
            let reach = size.height - level - 4
            let lift = level - 5
            for slot in 0..<days.reached where days.slots[slot].records {
                let top = CGPoint(x: middle(slot), y: level)
                if scene.hidden {
                    ink(rule(top.x, level, level + 5), frame.ink, LumenLabThread.lit, in: &context)
                    continue
                }
                strand(slot, from: top, length: reach * CGFloat(days.hang(slot)), in: &context)
                let rise = lift * CGFloat(days.rise(slot))
                if rise > 0 {
                    ink(rule(top.x, level, level - rise), frame.positive, strength(slot), in: &context)
                    frame.head(at: CGPoint(x: top.x, y: level - rise), color: frame.positive, in: &context)
                }
            }
            run(ground(level, in: &context), in: &context)
            if let chosen = scene.selection {
                frame.head(at: CGPoint(x: middle(chosen), y: level), color: frame.tint, in: &context)
            }
            today(CGPoint(x: end, y: level), in: &context)
        }

        private func strand(_ slot: Int, from top: CGPoint, length: CGFloat, in context: inout GraphicsContext) {
            guard length > 0 else { return }
            let base = strength(slot)
            let strength = min(base + (1 - base) * glow(top.x), 1)
            let foot = CGPoint(x: top.x, y: top.y + length)
            context.stroke(
                rule(top.x, top.y, foot.y),
                with: .linearGradient(
                    Gradient(colors: [frame.ink.opacity(strength), kind(slot).opacity(max(strength, 0.3))]),
                    startPoint: top, endPoint: foot),
                style: style)
            if days.breaks(slot) { gap(at: CGPoint(x: top.x, y: top.y + length * 0.7), in: &context) }
        }

        func pulse(in context: inout GraphicsContext) {
            let level: CGFloat = 22
            let reach = size.height - level - 4
            let lift = level - 5
            let seam = StrokeStyle(lineWidth: weight, lineCap: .butt, lineJoin: .round)
            var whole = Path()
            for slot in 0..<days.reached {
                let fall: CGFloat = scene.hidden ? (days.slots[slot].records ? 5 : 0) : reach * CGFloat(days.hang(slot))
                let crestRise: CGFloat = scene.hidden ? 0 : lift * CGFloat(days.rise(slot))
                let start = CGFloat(slot) * step
                let turn = crestRise > 0 && fall > 0 ? start + step / 2 : start + (crestRise > 0 ? step : 0)
                var crest = Path()
                crest.move(to: CGPoint(x: start, y: level))
                Self.bump(&crest, to: turn, base: level, peak: level - crestRise)
                var dip = Path()
                dip.move(to: CGPoint(x: turn, y: level))
                Self.bump(&dip, to: start + step, base: level, peak: level + fall)
                whole.addPath(crest)
                whole.addPath(dip)
                let shade = frame.ink.opacity(lit ? strength(slot) : LumenLabThread.out)
                context.stroke(
                    dip,
                    with: .linearGradient(
                        Gradient(colors: [shade, scene.hidden ? shade : kind(slot).opacity(max(strength(slot), 0.3))]),
                        startPoint: CGPoint(x: 0, y: level), endPoint: CGPoint(x: 0, y: level + max(fall, 1))),
                    style: seam)
                let tone = lit ? strength(slot) : LumenLabThread.out
                context.stroke(
                    crest, with: .color((crestRise > 0 ? frame.positive : frame.ink).opacity(tone)), style: seam)
                if !scene.hidden, days.breaks(slot) {
                    gap(at: CGPoint(x: (turn + start + step) / 2, y: level + fall * 0.7), in: &context)
                }
            }
            if end < size.width {
                ink(line(end, size.width, at: level), frame.ink, LumenLabThread.out, in: &context)
            }
            run(whole, in: &context)
            if let chosen = scene.selection {
                frame.head(at: CGPoint(x: middle(chosen), y: level), color: frame.tint, in: &context)
            }
            today(CGPoint(x: end, y: level), in: &context)
        }

        private static func bump(_ path: inout Path, to finish: CGFloat, base: CGFloat, peak: CGFloat) {
            guard let start = path.currentPoint?.x, finish > start else { return }
            guard peak != base else { return path.addLine(to: CGPoint(x: finish, y: base)) }
            let middle = (start + finish) / 2
            let pull = (finish - start) * 0.24
            path.addCurve(
                to: CGPoint(x: middle, y: peak), control1: CGPoint(x: start + pull, y: base),
                control2: CGPoint(x: middle - pull, y: peak))
            path.addCurve(
                to: CGPoint(x: finish, y: base), control1: CGPoint(x: middle + pull, y: peak),
                control2: CGPoint(x: finish - pull, y: base))
        }

        func course(in context: inout GraphicsContext) {
            let top: CGFloat = 6
            let plot = size.height - top - 16
            let foot = size.height - 3
            let zero = top + plot * CGFloat(scene.hidden ? 1 : days.level(0))
            frame.hairline(line(0, size.width, at: zero), in: &context)
            for slot in 0..<days.reached where days.slots[slot].records {
                ink(rule(middle(slot), foot - 5, foot), frame.ink, strength(slot), in: &context)
            }
            guard !scene.hidden, days.hasRecords else { return today(CGPoint(x: end, y: zero), in: &context) }
            var points = [CGPoint(x: 0, y: zero)]
            var path = Path()
            path.move(to: points[0])
            for slot in 0..<days.reached {
                let last = points[slot]
                let point = CGPoint(
                    x: min(CGFloat(slot + 1) * step, end), y: top + plot * CGFloat(days.level(days.course[slot])))
                let middle = (last.x + point.x) / 2
                path.addCurve(
                    to: point, control1: CGPoint(x: middle, y: last.y), control2: CGPoint(x: middle, y: point.y))
                points.append(point)
            }
            let colors = frame.plain || scene.mood.isEmpty ? [frame.ink] : scene.mood
            context.stroke(
                path,
                with: .linearGradient(
                    Gradient(colors: colors.map { $0.opacity(scene.selection == nil ? 1 : 0.45) }),
                    startPoint: .zero, endPoint: CGPoint(x: max(end, 1), y: 0)),
                style: StrokeStyle(lineWidth: weight + 0.8, lineCap: .round, lineJoin: .round))
            run(path, in: &context)
            if let chosen = scene.selection, chosen + 1 < points.count {
                let point = points[chosen + 1]
                frame.hairline(rule(point.x, min(point.y, zero), max(point.y, zero)), in: &context)
                frame.head(at: point, color: frame.tint, in: &context)
            }
            today(points[points.count - 1], in: &context)
        }

        func loom(in context: inout GraphicsContext) {
            guard let rows = days.rows else {
                let level = size.height / 2
                run(ground(level, in: &context), in: &context)
                for slot in 0..<days.reached where days.slots[slot].records {
                    knot(slot, at: CGPoint(x: middle(slot), y: level), limit: step - 1, in: &context)
                }
                return today(CGPoint(x: end, y: level), in: &context)
            }
            let cell = size.width / 7
            var whole = Path()
            for row in 0..<rows {
                let level = (CGFloat(row) + 0.5) * Self.pitch + 2
                let first = max(row * 7 - days.lead, 0)
                let last = min(row * 7 + 6 - days.lead, days.count - 1)
                let start = CGFloat(days.cell(first).column) * cell + 3
                let finish = CGFloat(days.cell(last).column + 1) * cell - 3
                let reach = days.today.map { CGFloat($0 - first + days.cell(first).column + 1) * cell - 3 }
                let turn =
                    reach.map { min(max($0, start), finish) }
                    ?? finish
                let past = lit ? turn : start
                if past < finish { ink(line(past, finish, at: level), frame.ink, LumenLabThread.out, in: &context) }
                if past > start {
                    ink(line(start, past, at: level), frame.ink, scene.selection == nil ? 0.5 : 0.3, in: &context)
                    whole.addPath(line(start, past, at: level))
                }
                if let today = days.today, (first...last).contains(today) {
                    self.today(CGPoint(x: turn, y: level), in: &context)
                }
            }
            run(whole, in: &context)
            for day in 0..<days.reached where days.slots[day].records {
                let place = days.cell(day)
                let center = CGPoint(
                    x: (CGFloat(place.column) + 0.5) * cell, y: (CGFloat(place.row) + 0.5) * Self.pitch + 2)
                knot(day, at: center, limit: Self.pitch - 3, in: &context)
            }
        }

        private func knot(_ slot: Int, at center: CGPoint, limit: CGFloat, in context: inout GraphicsContext) {
            let chosen = scene.selection == slot
            let strength = scene.selection == nil || chosen ? 1 : 0.3
            let side = scene.hidden ? 4 : min(3 + 9 * CGFloat(days.knot(slot)), max(limit, 3))
            let dot = Path(ellipseIn: CGRect(x: center.x - side / 2, y: center.y - side / 2, width: side, height: side))
            if scene.hidden || days.slots[slot].spent > 0 {
                context.fill(dot, with: .color((scene.hidden ? frame.ink : kind(slot)).opacity(strength)))
            }
            if !scene.hidden, days.slots[slot].income > 0 {
                let ring = max(side, 3) + 4
                context.stroke(
                    Path(ellipseIn: CGRect(x: center.x - ring / 2, y: center.y - ring / 2, width: ring, height: ring)),
                    with: .color(frame.positive.opacity(strength)), lineWidth: weight)
            }
            if chosen {
                let ring = max(side, 3) + 8
                context.stroke(
                    Path(ellipseIn: CGRect(x: center.x - ring / 2, y: center.y - ring / 2, width: ring, height: ring)),
                    with: .color(frame.tint), lineWidth: 1)
            }
        }
    }
#endif
