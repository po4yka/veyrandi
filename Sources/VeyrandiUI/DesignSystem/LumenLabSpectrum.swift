#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct LumenLabSpectrumGroup: Equatable, Sendable {
        let name: String
        let amount: Double
        let color: Color
    }

    extension LumenLabSpectrumGroup {
        static func sample(_ palette: NativePalette) -> [LumenLabSpectrumGroup] {
            [
                .init(name: "Housing", amount: 752.5, color: OverviewColors.category(CategoryColor.housing)),
                .init(name: "Groceries", amount: 310.2, color: OverviewColors.category(CategoryColor.groceries)),
                .init(name: "Eating out", amount: 188.4, color: OverviewColors.category(CategoryColor.eating)),
                .init(name: "Transport", amount: 96.1, color: OverviewColors.category(CategoryColor.transport)),
                .init(name: "Other", amount: 83.77, color: OverviewColors(palette: palette).neutral),
            ]
        }
    }

    struct LumenLabSpectrumPlan: Equatable, Sendable {
        let groups: [LumenLabSpectrumGroup]
        var hidden = false
        var selection: Int?

        var total: Double { groups.reduce(0) { $0 + $1.amount } }
        var counts: [Int] { LumenHeroThreads.split(groups.map(\.amount), into: LumenLabThread.count) }
    }

    enum LumenLabSpectrumMetrics {
        static let row: CGFloat = 32
        static let pitch: CGFloat = 2.3
        static let wedge = 0.24
        static let fan = 0.56
    }

    struct LumenLabSpectrumMark: View {
        let plan: LumenLabSpectrumPlan

        var body: some View {
            let height = LumenLabSpectrumMetrics.row * CGFloat(max(plan.groups.count, 1))
            return LumenLabMark(model: plan, height: height) { plan, frame, context, size in
                LumenLabSpectrumDrawing(plan: plan, frame: frame, size: size).draw(in: &context)
            }
        }
    }

    private struct LumenLabSpectrumDrawing {
        let plan: LumenLabSpectrumPlan
        let frame: LumenLabFrame
        let size: CGSize

        private var pitch: CGFloat { LumenLabSpectrumMetrics.pitch }
        private var middle: CGFloat { size.height / 2 }
        private var gate: CGFloat { size.width * LumenLabSpectrumMetrics.wedge }
        private var finish: CGFloat { size.width * LumenLabSpectrumMetrics.fan }

        private func entry(_ thread: Int) -> CGFloat {
            middle + (CGFloat(thread) - CGFloat(LumenLabThread.count - 1) / 2) * pitch
        }

        private func exit(_ place: Int, of count: Int, group: Int) -> CGFloat {
            LumenLabSpectrumMetrics.row * (CGFloat(group) + 0.5) + (CGFloat(place) - CGFloat(count - 1) / 2) * pitch
        }

        private func lead(_ thread: Int, from start: CGFloat, to end: CGFloat) -> Path {
            var path = Path()
            path.move(to: CGPoint(x: start, y: entry(thread)))
            path.addLine(to: CGPoint(x: end, y: entry(thread)))
            return path
        }

        private func branch(_ thread: Int, to level: CGFloat) -> Path {
            let bend = (finish - gate) / 2
            var path = Path()
            path.move(to: CGPoint(x: gate, y: entry(thread)))
            path.addCurve(
                to: CGPoint(x: finish, y: level), control1: CGPoint(x: gate + bend, y: entry(thread)),
                control2: CGPoint(x: finish - bend, y: level))
            return path
        }

        func draw(in context: inout GraphicsContext) {
            var leads = Path()
            for thread in 0..<LumenLabThread.count { leads.addPath(lead(thread, from: 0, to: gate)) }
            let base = plan.hidden ? LumenLabThread.out : LumenLabThread.lit
            frame.stroke(leads, frame.ink, base: base, width: size.width, in: &context)
            var thread = 0
            for (group, count) in plan.counts.enumerated() {
                let faded = plan.selection != nil && plan.selection != group
                let color = plan.hidden ? frame.ink : plan.groups[group].color
                var fan = Path()
                for place in 0..<count {
                    fan.addPath(branch(thread + place, to: exit(place, of: count, group: group)))
                }
                frame.stroke(
                    fan, color, base: base * (faded ? NativeChartStyle.dimOpacity : 1), width: size.width,
                    in: &context)
                if !plan.hidden, !faded { drawRuns(from: thread, count: count, group: group, in: &context) }
                thread += count
            }
            drawWedge(in: &context)
        }

        private func drawRuns(from first: Int, count: Int, group: Int, in context: inout GraphicsContext) {
            for place in 0..<count {
                let thread = first + place
                guard let turn = frame.turn(seed: LumenLabFrame.seed(thread), speed: 1) else { return }
                let reach = finish
                let front = (CGFloat(turn) * 1.3 - 0.1) * reach
                if front <= gate {
                    frame.run(
                        { lead(thread, from: $0, to: min($1, gate)) }, along: 0...reach, turn: turn, color: frame.tint,
                        in: &context)
                } else {
                    let level = exit(place, of: count, group: group)
                    let part = min(max((front - gate) / (finish - gate), 0), 1)
                    let tail = max(part - 0.4, 0)
                    context.stroke(
                        branch(thread, to: level).trimmedPath(from: tail, to: part),
                        with: .color((frame.dark ? Color.white : plan.groups[group].color).opacity(0.7)),
                        style: StrokeStyle(lineWidth: frame.weight + 0.7, lineCap: .round))
                }
            }
        }

        private func drawWedge(in context: inout GraphicsContext) {
            let half = CGFloat(LumenLabThread.count) * pitch / 2 + 10
            var wedge = Path()
            wedge.move(to: CGPoint(x: gate, y: middle - half))
            wedge.addLine(to: CGPoint(x: gate + 11, y: middle + half))
            wedge.addLine(to: CGPoint(x: gate - 11, y: middle + half))
            wedge.closeSubpath()
            frame.hairline(wedge, in: &context)
            guard !frame.plain else { return }
            var lit = Path()
            lit.move(to: CGPoint(x: gate - 11, y: middle + half))
            lit.addLine(to: CGPoint(x: gate, y: middle - half))
            context.stroke(lit, with: .color(.white.opacity(frame.dark ? 0.4 : 0.7)), lineWidth: 1)
        }
    }

    struct LumenLabSpectrumHero: View {
        var hidden = false
        @State private var selection: Int?
        @Environment(\.nativePalette) private var palette

        private var groups: [LumenLabSpectrumGroup] { LumenLabSpectrumGroup.sample(palette) }

        var body: some View {
            let plan = LumenLabSpectrumPlan(groups: groups, hidden: hidden, selection: selection)
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: selection.map { groups[$0].name } ?? "Expense · September")
                    .font(.subheadline).foregroundStyle(Lumen.secondaryInk)
                LumenMoneyText(
                    money: LumenLabText.money(selection.map { groups[$0].amount } ?? plan.total), size: .hero
                )
                .environment(\.amountsHidden, hidden)
                LumenLabSpectrumMark(plan: plan)
                    .overlay {
                        GeometryReader { proxy in
                            rows(plan)
                                .frame(width: proxy.size.width * (1 - LumenLabSpectrumMetrics.fan) - 8)
                                .frame(maxWidth: .infinity, alignment: .trailing)
                        }
                    }
                    .padding(.top, 12)
            }
            .nativeScrubHaptic(selection)
        }

        private func share(_ group: LumenLabSpectrumGroup, of plan: LumenLabSpectrumPlan) -> Int {
            Int((group.amount / max(plan.total, 1) * 100).rounded())
        }

        private func rows(_ plan: LumenLabSpectrumPlan) -> some View {
            VStack(spacing: 0) {
                ForEach(Array(plan.groups.enumerated()), id: \.offset) { index, group in
                    Button {
                        selection = selection == index ? nil : index
                    } label: {
                        HStack(spacing: 8) {
                            Text(verbatim: group.name).font(.subheadline).foregroundStyle(.primary)
                            Spacer(minLength: 4)
                            Text(verbatim: hidden ? "•••" : "\(share(group, of: plan)) %")
                                .font(.subheadline).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                        }
                        .frame(height: LumenLabSpectrumMetrics.row)
                        .contentShape(.rect)
                        .opacity(selection == nil || selection == index ? 1 : NativeChartStyle.dimOpacity)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
#endif
