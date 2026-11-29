#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiCore

    struct LumenLabReservePlan: Equatable, Sendable {
        let reserve: LumenLabReserve
        var plannedDay: Int?
        var planned = 0.0
        var hidden = false
        var cut: Int?
        var incomplete = false
        var parts: [[Double]] = []

        var mood: LumenHeroMood { hidden || incomplete ? .neutral : reserve.mood }
    }

    enum LumenLabReserveMetrics {
        static let pitch: CGFloat = 3
        static let pad: CGFloat = 6
        static var height: CGFloat {
            pad * 2 + pitch * CGFloat(LumenLabThread.count + LumenLabReserve.overLimit + 1)
        }
    }

    struct LumenLabReserveMark: View {
        let plan: LumenLabReservePlan

        var body: some View {
            LumenLabMark(model: plan, height: LumenLabReserveMetrics.height) { plan, frame, context, size in
                LumenLabReserveDrawing(plan: plan, frame: frame, width: size.width).draw(in: &context)
            }
        }
    }

    private struct LumenLabReserveDrawing {
        let plan: LumenLabReservePlan
        let frame: LumenLabFrame
        let width: CGFloat

        private var reserve: LumenLabReserve { plan.reserve }
        private var pitch: CGFloat { LumenLabReserveMetrics.pitch }
        private var top: CGFloat { LumenLabReserveMetrics.pad }
        private var base: CGFloat { top + pitch * CGFloat(LumenLabThread.count) }
        private var today: CGFloat { place(day: reserve.elapsed) }
        private var shows: Bool { reserve.hasData && !plan.hidden }
        private var litNow: Int { shows ? reserve.lit(spent: reserve.total) : 0 }

        private func level(_ thread: Int) -> CGFloat {
            top + pitch * (CGFloat(LumenLabThread.count - 1 - thread) + 0.5)
        }

        private func place(day: Int) -> CGFloat {
            width * CGFloat(day) / CGFloat(max(reserve.days, 1))
        }

        private func edge(_ amount: Double) -> CGFloat {
            top + (base - top) * CGFloat(min(max(amount / max(reserve.limit, 1), 0), 1))
        }

        private func line(_ level: CGFloat, from start: CGFloat, to end: CGFloat) -> Path {
            var path = Path()
            path.move(to: CGPoint(x: start, y: level))
            path.addLine(to: CGPoint(x: end, y: level))
            return path
        }

        func draw(in context: inout GraphicsContext) {
            drawThreads(in: &context)
            guard shows else { return }
            drawOver(in: &context)
            drawGuides(in: &context)
            for thread in 0..<litNow {
                if let turn = frame.turn(
                    seed: LumenLabFrame.seed(thread), speed: LumenLabThread.speed(pace: reserve.pace))
                {
                    let level = level(thread)
                    frame.run(
                        { line(level, from: $0, to: $1) }, along: 0...today, turn: turn, color: frame.tint,
                        in: &context)
                }
                frame.head(at: CGPoint(x: today, y: level(thread)), color: frame.tint, in: &context)
            }
            if let cut = plan.cut {
                let start = place(day: cut + 1)
                context.blendMode = .destinationOut
                context.fill(
                    Path(CGRect(x: start, y: 0, width: width - start, height: LumenLabReserveMetrics.height)),
                    with: .color(.black.opacity(0.6)))
            }
        }

        private func drawThreads(in context: inout GraphicsContext) {
            var lit = Path()
            var out = Path()
            for thread in 0..<LumenLabThread.count {
                let level = level(thread)
                let end = shows ? reserve.outDay(thread).map { place(day: $0 + 1) } ?? today : 0
                if end > 0 { lit.addPath(line(level, from: 0, to: end)) }
                out.addPath(line(level, from: end, to: width))
            }
            frame.stroke(out, frame.ink, base: LumenLabThread.out, width: width, in: &context)
            frame.stroke(lit, frame.ink, base: LumenLabThread.lit, width: width, in: &context)
        }

        private func drawOver(in context: inout GraphicsContext) {
            var path = Path()
            for thread in 0..<LumenLabReserve.overLimit {
                guard let day = reserve.overDay(thread) else { break }
                path.addPath(line(base + pitch * (CGFloat(thread) + 0.5), from: place(day: day + 1), to: today))
            }
            frame.stroke(path, frame.negative, base: LumenLabThread.lit, width: width, in: &context)
        }

        private func drawGuides(in context: inout GraphicsContext) {
            frame.hairline(line(base, from: 0, to: width), in: &context)
            var pace = Path()
            pace.move(to: CGPoint(x: 0, y: top))
            pace.addLine(to: CGPoint(x: width, y: base))
            frame.hairline(pace, in: &context)
            var steps = Path()
            var before = 0.0
            steps.move(to: CGPoint(x: 0, y: edge(0)))
            for (day, amount) in reserve.spent.enumerated() {
                steps.addLine(to: CGPoint(x: place(day: day + 1), y: edge(before)))
                steps.addLine(to: CGPoint(x: place(day: day + 1), y: edge(amount)))
                before = amount
            }
            context.stroke(
                steps, with: .color(frame.ink.opacity(NativeChartStyle.outlineOpacity)),
                style: StrokeStyle(lineWidth: frame.plain ? 2 : 1, lineJoin: .round))
            if let day = plan.plannedDay, day >= reserve.elapsed {
                var planned = Path()
                planned.move(to: CGPoint(x: today, y: edge(reserve.total)))
                planned.addLine(to: CGPoint(x: place(day: day + 1), y: edge(reserve.total)))
                planned.addLine(to: CGPoint(x: place(day: day + 1), y: edge(reserve.total + plan.planned)))
                planned.addLine(to: CGPoint(x: width, y: edge(reserve.total + plan.planned)))
                frame.hairline(planned, in: &context, dash: NativeChartStyle.dash)
            }
            var marker = Path()
            marker.move(to: CGPoint(x: today, y: 0))
            marker.addLine(to: CGPoint(x: today, y: LumenLabReserveMetrics.height))
            frame.hairline(marker, in: &context, dash: [1, 3])
        }
    }

    enum LumenLabReservePreset: String, CaseIterable, Sendable {
        case under
        case overPace
        case overLimit
        case empty
        case hidden
        case firstDay
        case lastDay
        case fewDays
        case incomplete

        static let daily: [Double] = [22, 0, 35, 18, 0, 64, 12, 41, 9, 0, 27, 55, 0, 16, 38, 0, 71, 24]
        static let kinds = [1, 1, 2, 3, 3, 0, 3, 1, 2, 2, 1, 0, 0, 3, 2, 2, 0, 1]
        static let names = ["Housing", "Groceries", "Eating out", "Transport"]

        var title: String {
            switch self {
            case .under: "Slower than the even pace"
            case .overPace: "Faster, within the limit"
            case .overLimit: "Over the limit"
            case .empty: "No budget"
            case .hidden: "Hidden amounts"
            case .firstDay: "The first day"
            case .lastDay: "The last day"
            case .fewDays: "A period of five days"
            case .incomplete: "Incomplete"
            }
        }

        var limit: Double {
            switch self {
            case .empty: 0
            case .fewDays: 300
            default: 1200
            }
        }

        var days: Int { self == .fewDays ? 5 : 30 }

        var elapsed: Int {
            switch self {
            case .empty: 0
            case .firstDay: 1
            case .lastDay: 30
            case .fewDays: 3
            default: 18
            }
        }

        private var factor: Double {
            switch self {
            case .overPace: 1.9
            case .overLimit: 2.9
            case .lastDay: 1.6
            case .fewDays: 2.2
            default: 1
            }
        }

        var plannedDay: Int? {
            switch self {
            case .under, .overPace, .overLimit, .hidden, .firstDay: 24
            default: nil
            }
        }

        var parts: [[Double]] {
            (0..<elapsed).map { day in
                let index = day % Self.daily.count
                var part = Array(repeating: 0.0, count: Self.names.count)
                part[Self.kinds[index]] = Self.daily[index] * factor
                return part
            }
        }

        var reserve: LumenLabReserve {
            var sum = 0.0
            let spent = parts.map { part -> Double in
                sum += part.reduce(0, +)
                return sum
            }
            return LumenLabReserve(limit: limit, days: days, spent: spent)
        }

        var mood: LumenHeroMood { plan(cut: nil).mood }

        func plan(cut: Int?) -> LumenLabReservePlan {
            LumenLabReservePlan(
                reserve: reserve, plannedDay: plannedDay, planned: 180, hidden: self == .hidden, cut: cut,
                incomplete: self == .incomplete, parts: parts)
        }
    }

    enum LumenLabText {
        static func money(_ amount: Double) -> Money? {
            let cents = Int((abs(amount) * 100).rounded())
            let text = (amount < 0 ? "-" : "") + "\(cents / 100)." + (cents % 100 < 10 ? "0" : "") + "\(cents % 100)"
            do {
                return try Money(text, currency: Currency(code: "EUR"))
            } catch {
                return nil
            }
        }
    }
#endif
