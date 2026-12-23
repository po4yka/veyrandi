#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiCore
    import VeyrandiPresentation

    struct LumenLabWorkDaysPage: View {
        enum Form: String, CaseIterable {
            case wound, weeks
        }

        enum Sample: String, CaseIterable {
            case normal, over, noIncome, hidden
        }

        private struct Part {
            let name: String
            let color: CategoryColor?
            let days: Double
        }

        private static let costs = [
            Part(name: "Housing", color: .housing, days: 6), Part(name: "Groceries", color: .groceries, days: 3.2),
            Part(name: "Transport", color: .transport, days: 1.3), Part(name: "Health", color: .health, days: 0.8),
            Part(name: "Other", color: nil, days: 1.1),
        ]

        @State private var form = LumenLabChoice<Form>.launched(0, or: .wound)
        @State private var sample = LumenLabChoice<Sample>.launched(1, or: .normal)
        @State private var selected: Int? = LumenLabLaunch.state.split(separator: ".").last.flatMap { Int($0) }

        private var month: LumenLabWorkMonth {
            if sample == .hidden { return LumenLabWorkMonth(earned: 20, parts: []) }
            let earned: Double? =
                switch sample {
                case .normal, .hidden: 21
                case .over: 10
                case .noIncome: nil
                }
            return LumenLabWorkMonth(earned: earned, parts: Self.costs.map(\.days))
        }

        var body: some View {
            VStack(alignment: .leading, spacing: Lumen.cardGap) {
                LumenLabChoice(title: "form", selection: $form)
                LumenLabChoice(title: "sample", selection: $sample)
                VStack(alignment: .leading, spacing: 18) {
                    if sample == .hidden {
                        LumenLabReadout(label: "November", figure: "••••", unit: "", detail: "Amounts are hidden")
                    } else {
                        readout
                    }
                    mark
                    if sample != .hidden { rows }
                }
                .lumenCard()
            }
        }

        private var readout: some View {
            let month = month
            if let selected {
                let part = Self.costs[selected]
                let span = month.span(selected)
                let first = Int(span.lowerBound) + 1
                let last = Int(span.upperBound.rounded(.up))
                return LumenLabReadout(
                    label: part.name, figure: LumenLabDays.text(part.days), unit: "work days",
                    detail: (first == last ? "Day \(first)" : "Days \(first) to \(last)")
                        + " · \(LumenLabDays.money(part.days))", tint: Lumen.category(part.color))
            }
            let spent = LumenLabDays.text(month.spent)
            guard let earned = month.earned else {
                return LumenLabReadout(
                    label: "November", figure: spent, unit: "work days", detail: "No income is recorded for November")
            }
            let detail =
                month.over > 0
                ? "You spent \(LumenLabDays.text(month.over)) work days more than you earned"
                : month.firstOwnDay.map { "From day \($0) you work for yourself" } ?? "You spent all that you earned"
            return LumenLabReadout(
                label: "November", figure: spent, unit: "of \(LumenLabDays.text(earned)) work days", detail: detail)
        }

        private var mark: some View {
            let month = month
            let model = LumenLabWorkDaysMark(
                month: month, colors: Self.costs.map { Lumen.category($0.color) }, selected: selected,
                hidden: sample == .hidden)
            return VStack(alignment: .leading, spacing: 6) {
                Group {
                    switch form {
                    case .wound:
                        LumenLabMark(model: model, height: 132) { $0.wound(in: $1, &$2, $3) }
                    case .weeks:
                        LumenLabMark(model: model, height: 132) { $0.weeks(in: $1, &$2, $3) }
                    }
                }
                .frame(maxWidth: CGFloat(month.passes) * 30)
                .lumenLabScrub(count: month.passes, selection: pass, holds: true)
                .allowsHitTesting(sample != .hidden)
                if sample != .hidden {
                    LumenLabAxis(labels: [
                        LumenLabAxisLabel(place: 0, text: "1"),
                        LumenLabAxisLabel(place: 1, text: LumenLabDays.text(month.length)),
                    ])
                    .frame(maxWidth: CGFloat(month.passes) * 30)
                }
            }
        }

        private var pass: Binding<Int?> {
            let month = month
            return Binding {
                selected.map { Int(month.span($0).lowerBound / month.pass) }
            } set: { index in
                selected = index.flatMap { month.part(inPass: $0) }
            }
        }

        private var rows: some View {
            VStack(spacing: 0) {
                ForEach(Self.costs.indices, id: \.self) { index in
                    let part = Self.costs[index]
                    LumenLabThreadRow(
                        name: part.name, value: LumenLabDays.text(part.days), tint: Lumen.category(part.color),
                        selected: selected == index
                    ) {
                        selected = selected == index ? nil : index
                    } below: {
                        EmptyView()
                    }
                    .accessibilityLabel(Text(verbatim: "\(part.name), \(LumenLabDays.text(part.days)) work days"))
                }
            }
        }
    }

    struct LumenLabWorkDaysMark: Sendable {
        let month: LumenLabWorkMonth
        let colors: [Color]
        let selected: Int?
        let hidden: Bool

        private struct Piece {
            let span: ClosedRange<Double>
            let color: Color
            let strength: Double
            let head: Color?
        }

        private func pieces(_ frame: LumenLabFrame) -> [Piece] {
            guard !hidden else {
                return [Piece(span: 0...month.length, color: frame.ink, strength: 0.3, head: nil)]
            }
            let faded = frame.plain ? 0.45 : 0.25
            var pieces: [Piece] = []
            let earned = month.earned ?? month.length
            for index in month.parts.indices {
                let span = month.span(index)
                let strength = selected.map { $0 == index ? 1 : faded } ?? (frame.plain ? 1 : 0.75)
                let color = selected == index ? colors[index] : frame.ink
                let head = selected == nil || selected == index ? colors[index] : nil
                if span.lowerBound < earned {
                    let end = min(span.upperBound, earned)
                    pieces.append(Piece(span: span.lowerBound...end, color: color, strength: strength, head: head))
                }
                if span.upperBound > earned {
                    let start = max(span.lowerBound, earned)
                    pieces.append(
                        Piece(
                            span: start...span.upperBound, color: selected == index ? color : frame.negative,
                            strength: selected == nil ? 1 : strength, head: start == span.lowerBound ? head : nil))
                }
            }
            if month.left > 0 {
                pieces.append(
                    Piece(
                        span: month.spent...month.length, color: frame.positive,
                        strength: selected == nil ? 1 : faded, head: selected == nil ? frame.positive : nil))
            }
            return pieces
        }

        func wound(in frame: LumenLabFrame, _ context: inout GraphicsContext, _ size: CGSize) {
            let winding = LumenLabWinding(
                passes: month.passes, pass: month.pass, size: size, inset: frame.weight * 2)
            let gap = 0.03 * month.pass
            for piece in pieces(frame) {
                let (start, end) = (piece.span.lowerBound, piece.span.upperBound)
                guard end - start > gap * 2 else { continue }
                let path = winding.path(from: start == 0 ? 0 : start + gap, to: end == month.length ? end : end - gap)
                frame.stroke(path, piece.color, base: piece.strength, width: size.width, in: &context)
                if let head = piece.head { frame.dot(at: winding.point(at: start), color: head, in: &context) }
            }
        }

        func weeks(in frame: LumenLabFrame, _ context: inout GraphicsContext, _ size: CGSize) {
            let count = month.passes
            let gap: CGFloat = 9
            let edge = frame.weight * 2
            let gaps = CGFloat((count - 1) / 5) * gap
            let pitch = (size.width - edge * 2 - gaps) / CGFloat(max(count - 1, 1))
            let (top, bottom) = (edge, size.height - edge)
            func place(_ day: Int, _ part: Double) -> CGPoint {
                CGPoint(
                    x: edge + CGFloat(day) * pitch + CGFloat(day / 5) * gap, y: top + (bottom - top) * CGFloat(part))
            }
            for piece in pieces(frame) {
                let (start, end) = (piece.span.lowerBound / month.pass, piece.span.upperBound / month.pass)
                var path = Path()
                for day in Int(start)..<Int(end.rounded(.up)) {
                    let from = max(start - Double(day), 0)
                    let last = min(end - Double(day), 1)
                    path.move(to: place(day, from + (from > 0 ? 0.03 : 0)))
                    path.addLine(to: place(day, last - (last < 1 ? 0.03 : 0)))
                }
                frame.stroke(path, piece.color, base: piece.strength, width: size.width, in: &context)
                if let head = piece.head {
                    frame.dot(at: place(Int(start), start - Double(Int(start))), color: head, in: &context)
                }
            }
        }
    }

    struct LumenLabWinding {
        let passes: Int
        let pass: Double
        let size: CGSize
        let inset: CGFloat

        private var pitch: CGFloat { (size.width - inset * 2) / CGFloat(max(passes - 1, 1)) }
        private var top: CGFloat { inset + pitch / 2 }
        private var bottom: CGFloat { size.height - inset - pitch / 2 }

        func point(at day: Double) -> CGPoint {
            let place = day / pass
            let index = min(Int(place), passes - 1)
            return point(index, CGFloat(place) - CGFloat(index))
        }

        private func point(_ index: Int, _ part: CGFloat) -> CGPoint {
            let rise = (bottom - top) * part
            return CGPoint(x: inset + CGFloat(index) * pitch, y: index.isMultiple(of: 2) ? bottom - rise : top + rise)
        }

        func path(from start: Double, to end: Double) -> Path {
            var path = Path()
            path.move(to: point(at: start))
            let last = end / pass
            var index = min(Int(start / pass), passes - 1)
            while Double(index) < last {
                let part = min(last - Double(index), 1)
                path.addLine(to: point(index, CGFloat(part)))
                if Double(index + 1) < last {
                    let rises = index.isMultiple(of: 2)
                    let turn = CGPoint(x: inset + (CGFloat(index) + 0.5) * pitch, y: rises ? top : bottom)
                    path.addArc(
                        center: turn, radius: pitch / 2, startAngle: .degrees(180), endAngle: .degrees(0),
                        clockwise: !rises)
                }
                index += 1
            }
            return path
        }
    }
#endif
