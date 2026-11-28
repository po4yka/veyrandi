#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiCore

    struct LumenLabReservePlan: Equatable, Sendable {
        let reserve: LumenLabReserve
        var plannedDay: Int?
        var planned = 0.0
        var hidden = false
        var cut: Int?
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

        static let limit = 1200.0
        static let days = 30
        static let daily: [Double] = [22, 0, 35, 18, 0, 64, 12, 41, 9, 0, 27, 55, 0, 16, 38, 0, 71, 24]

        var title: String {
            switch self {
            case .under: "Slower than the even pace"
            case .overPace: "Faster, within the limit"
            case .overLimit: "Over the limit"
            case .empty: "No budget"
            case .hidden: "Hidden amounts"
            }
        }

        private var factor: Double {
            switch self {
            case .under, .hidden: 1
            case .overPace: 1.9
            case .overLimit: 2.9
            case .empty: 0
            }
        }

        var reserve: LumenLabReserve {
            guard self != .empty else { return LumenLabReserve(limit: 0, days: Self.days, spent: []) }
            var sum = 0.0
            let spent = Self.daily.map { day -> Double in
                sum += day * factor
                return sum
            }
            return LumenLabReserve(limit: Self.limit, days: Self.days, spent: spent)
        }

        var mood: LumenLabMood { self == .hidden ? .neutral : reserve.mood }
    }

    struct LumenLabReserveHero: View {
        let preset: LumenLabReservePreset
        @State private var selection: Int?

        var body: some View {
            let reserve = preset.reserve
            let chosen = selection.flatMap { reserve.spent.indices.contains($0) ? reserve.spent[$0] : nil }
            let spent = chosen ?? reserve.total
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: caption(reserve)).font(.subheadline).foregroundStyle(Lumen.secondaryInk)
                LumenMoneyText(money: LumenLabText.money(reserve.limit - spent), size: .hero)
                    .environment(\.amountsHidden, preset == .hidden)
                LumenLabReserveMark(
                    plan: LumenLabReservePlan(
                        reserve: reserve, plannedDay: 24, planned: 180, hidden: preset == .hidden, cut: selection)
                )
                .lumenLabScrub(count: max(reserve.elapsed, 1), selection: $selection)
                .padding(.top, 12)
                HStack {
                    Text(verbatim: "1 Sep")
                    Spacer()
                    Text(verbatim: reserve.hasData ? "Day \(reserve.elapsed) of \(reserve.days)" : "No budget")
                    Spacer()
                    Text(verbatim: "30 Sep")
                }
                .font(.caption).foregroundStyle(Lumen.secondaryInk)
            }
        }

        private func caption(_ reserve: LumenLabReserve) -> String {
            guard reserve.hasData else { return "Budget · September" }
            if let selection { return "Left on \(selection + 1) Sep" }
            return reserve.remaining < 0 ? "Over the limit · September" : "Left · September"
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
