#if os(iOS) && DEBUG
    import SwiftUI

    struct LumenLabDayPlan: Equatable, Sendable {
        let spent: [Double]
        let income: [Double]
        let today: Int
        var hidden = false
        var selection: Int?

        static let sample = LumenLabDayPlan(
            spent: [
                22, 0, 35, 18, 0, 64, 12, 41, 9, 0, 27, 55, 0, 16, 38, 0, 71, 24, 13, 0, 46, 31, 8, 59, 0, 0, 0, 0,
                0, 0,
            ],
            income: [2400, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1010, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
            today: 23)
    }

    struct LumenLabDayMark: View {
        let plan: LumenLabDayPlan

        var body: some View {
            LumenLabMark(model: plan, height: LumenLabDayDrawing.height) { plan, frame, context, size in
                LumenLabDayDrawing.draw(plan, frame, &context, size)
            }
        }
    }

    enum LumenLabDayDrawing {
        static let height: CGFloat = 44
        static let line: CGFloat = 16
        static let lift: CGFloat = 10

        static func draw(
            _ plan: LumenLabDayPlan, _ frame: LumenLabFrame, _ context: inout GraphicsContext, _ size: CGSize
        ) {
            let step = size.width / CGFloat(max(plan.spent.count, 1))
            let most = max(plan.spent.max() ?? 0, 1)
            let reach = size.height - line - 4
            var base = Path()
            base.move(to: CGPoint(x: 0, y: line))
            base.addLine(to: CGPoint(x: size.width, y: line))
            frame.hairline(base, in: &context)
            context.fill(
                Path(
                    roundedRect: CGRect(x: CGFloat(plan.today) * step, y: 0, width: step, height: size.height),
                    cornerRadius: step / 2),
                with: .color(frame.ink.opacity(NativeChartStyle.plannedBaseOpacity)))
            guard !plan.hidden else { return }
            for day in plan.spent.indices {
                let place = (CGFloat(day) + 0.5) * step
                let chosen = plan.selection == day
                let color = chosen ? frame.tint : frame.ink
                var tick = Path()
                tick.move(to: CGPoint(x: place, y: line))
                if day > plan.today {
                    tick.addLine(to: CGPoint(x: place, y: line + 2))
                    frame.stroke(tick, frame.ink, base: LumenLabThread.out, width: size.width, in: &context)
                    continue
                }
                if plan.spent[day] > 0 {
                    tick.addLine(to: CGPoint(x: place, y: line + reach * CGFloat(plan.spent[day] / most)))
                    frame.stroke(tick, color, base: chosen ? 1 : LumenLabThread.lit, width: size.width, in: &context)
                }
                if plan.income[day] > 0 {
                    var stem = Path()
                    stem.move(to: CGPoint(x: place, y: line))
                    stem.addLine(to: CGPoint(x: place, y: line - lift))
                    frame.stroke(stem, frame.positive, base: LumenLabThread.lit, width: size.width, in: &context)
                    frame.head(at: CGPoint(x: place, y: line - lift), color: frame.positive, in: &context)
                }
                if chosen { frame.head(at: CGPoint(x: place, y: line), color: frame.tint, in: &context) }
            }
        }
    }

    struct LumenLabDayLineHero: View {
        var hidden = false
        @State private var selection: Int?

        var body: some View {
            var plan = LumenLabDayPlan.sample
            plan.hidden = hidden
            plan.selection = selection
            return ScrollViewReader { reader in
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text(verbatim: "Income 3,410 €")
                        Spacer()
                        Text(verbatim: "Expense 630 €")
                        Spacer()
                        Text(verbatim: "Difference +2,780 €")
                    }
                    .font(.subheadline).foregroundStyle(Lumen.secondaryInk)
                    LumenLabDayMark(plan: plan)
                        .lumenLabScrub(count: plan.spent.count, selection: $selection, holds: true)
                        .accessibilityRepresentation { Text(verbatim: "Days of September") }
                    ForEach(Array(plan.spent.enumerated().reversed()), id: \.offset) { day, amount in
                        if amount > 0, day <= plan.today {
                            HStack {
                                Text(verbatim: "\(day + 1) Sep").font(.subheadline)
                                Spacer()
                                Text(verbatim: hidden ? "•••" : "−\(Int(amount)) €")
                                    .font(.subheadline).monospacedDigit()
                            }
                            .lumenCard()
                            .id(day)
                        }
                    }
                }
                .onChange(of: selection) { _, day in
                    guard let day else { return }
                    withAnimation(Motion.settle()) { reader.scrollTo(day, anchor: .center) }
                }
            }
        }
    }
#endif
