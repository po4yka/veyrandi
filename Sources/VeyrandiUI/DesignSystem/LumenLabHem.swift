#if os(iOS) && DEBUG
    import SwiftUI

    struct LumenLabHemPlan: Equatable, Sendable {
        let snapshots: [LumenLabSnapshot]
        var hidden = false
        var selection: Int?

        var nets: [Double] { snapshots.map(\.net) }
    }

    enum LumenLabHemMetrics {
        static let height: CGFloat = 148
        static let pad: CGFloat = 8
    }

    struct LumenLabHemMark: View {
        let plan: LumenLabHemPlan

        var body: some View {
            LumenLabMark(model: plan, height: LumenLabHemMetrics.height) { plan, frame, context, size in
                LumenLabHemDrawing(plan: plan, frame: frame, size: size).draw(in: &context)
            }
        }
    }

    private struct LumenLabHemDrawing {
        let plan: LumenLabHemPlan
        let frame: LumenLabFrame
        let size: CGSize

        private var pad: CGFloat { LumenLabHemMetrics.pad }
        private var above: Double { max(plan.snapshots.map { max($0.assets, $0.net) }.max() ?? 0, 0) }
        private var below: Double { max(plan.snapshots.map { max($0.liabilities, -$0.net) }.max() ?? 0, 0) }
        private var unit: CGFloat { (size.height - pad * 2) / CGFloat(max(above + below, 1)) }
        private var zero: CGFloat { pad + CGFloat(above) * unit }

        private func place(_ index: Int) -> CGFloat {
            guard plan.snapshots.count > 1 else { return size.width / 2 }
            return pad + (size.width - pad * 2) * CGFloat(index) / CGFloat(plan.snapshots.count - 1)
        }

        private func level(_ value: Double) -> CGFloat { zero - CGFloat(value) * unit }

        private func ray(_ index: Int, to value: Double) -> Path {
            var path = Path()
            path.move(to: CGPoint(x: place(index), y: zero))
            path.addLine(to: CGPoint(x: place(index), y: level(value)))
            return path
        }

        private var hem: Path {
            var path = Path()
            path.addLines(plan.nets.enumerated().map { CGPoint(x: place($0.offset), y: level($0.element)) })
            return path
        }

        func draw(in context: inout GraphicsContext) {
            var line = Path()
            line.move(to: CGPoint(x: 0, y: zero))
            line.addLine(to: CGPoint(x: size.width, y: zero))
            frame.hairline(line, in: &context)
            guard !plan.hidden, !plan.snapshots.isEmpty else { return }
            drawRays(in: &context)
            drawHem(in: &context)
            if let turn = frame.turn(seed: 0, speed: LumenLabHem.speed(plan.nets) * 1.6), plan.snapshots.count > 1 {
                let front = min(max(turn * 1.3 - 0.1, 0), 1)
                context.stroke(
                    hem.trimmedPath(from: max(front - 0.18, 0), to: front),
                    with: .color((frame.dark ? Color.white : frame.tint).opacity(0.75)),
                    style: StrokeStyle(lineWidth: NativeChartStyle.currentLineWidth + 1, lineCap: .round))
            }
        }

        private func drawRays(in context: inout GraphicsContext) {
            var owned = Path()
            var owed = Path()
            for (index, snapshot) in plan.snapshots.enumerated() where plan.selection != index {
                owned.addPath(ray(index, to: snapshot.assets))
                owed.addPath(ray(index, to: -max(snapshot.liabilities, Double(frame.weight / unit))))
            }
            frame.stroke(owned, frame.ink, base: 0.5, width: size.width, in: &context)
            frame.stroke(owed, frame.ink, base: LumenLabThread.out, width: size.width, in: &context)
            guard let index = plan.selection, plan.snapshots.indices.contains(index) else { return }
            let snapshot = plan.snapshots[index]
            frame.stroke(ray(index, to: snapshot.assets), frame.ink, base: 1, width: size.width, in: &context)
            frame.stroke(ray(index, to: -snapshot.liabilities), frame.ink, base: 0.6, width: size.width, in: &context)
        }

        private func drawHem(in context: inout GraphicsContext) {
            let points = plan.nets.enumerated().map { CGPoint(x: place($0.offset), y: level($0.element)) }
            guard let last = points.last else { return }
            if points.count > 1 {
                var earlier = Path()
                earlier.addLines(Array(points.dropLast()))
                context.stroke(
                    earlier, with: .color(frame.neutral),
                    style: StrokeStyle(lineWidth: NativeChartStyle.earlierLineWidth, lineCap: .round, lineJoin: .round))
                var current = Path()
                current.addLines(Array(points.suffix(2)))
                context.stroke(
                    current, with: .color(frame.tint),
                    style: StrokeStyle(lineWidth: NativeChartStyle.currentLineWidth, lineCap: .round))
            }
            let mark = plan.selection.flatMap { points.indices.contains($0) ? points[$0] : nil } ?? last
            frame.head(at: mark, color: frame.tint, in: &context)
        }
    }

    enum LumenLabHemPreset: String, CaseIterable, Sendable {
        case growth
        case slow
        case negative
        case single
        case hidden

        var title: String {
            switch self {
            case .growth: "Fast growth"
            case .slow: "Slow change"
            case .negative: "Negative net worth"
            case .single: "One snapshot"
            case .hidden: "Hidden amounts"
            }
        }

        var snapshots: [LumenLabSnapshot] {
            switch self {
            case .growth, .hidden:
                zip(
                    [21.0, 21.8, 23.1, 22.4, 24.9, 26.2, 27.0, 28.8, 30.1, 31.4, 33.0, 34.6],
                    [9.0, 8.8, 8.6, 8.9, 8.2, 8.0, 7.7, 7.5, 7.2, 7.0, 6.8, 6.5]
                ).map { LumenLabSnapshot(assets: $0 * 1000, liabilities: $1 * 1000) }
            case .slow:
                zip(
                    [21.0, 21.1, 21.0, 21.3, 21.2, 21.4, 21.5, 21.4, 21.6, 21.7, 21.6, 21.8],
                    [9.0, 9.0, 8.9, 9.0, 8.9, 8.9, 8.8, 8.8, 8.8, 8.7, 8.7, 8.7]
                ).map { LumenLabSnapshot(assets: $0 * 1000, liabilities: $1 * 1000) }
            case .negative:
                zip([3.2, 3.4, 3.1, 3.8, 4.1, 4.4], [9.4, 9.1, 8.9, 8.6, 8.2, 7.9])
                    .map { LumenLabSnapshot(assets: $0 * 1000, liabilities: $1 * 1000) }
            case .single:
                [LumenLabSnapshot(assets: 21000, liabilities: 9000)]
            }
        }

        var mood: LumenLabMood {
            self == .hidden ? .neutral : LumenLabHem.mood(net: snapshots.last?.net)
        }
    }

    struct LumenLabHemHero: View {
        let preset: LumenLabHemPreset
        @State private var selection: Int?

        var body: some View {
            let snapshots = preset.snapshots
            let shown = selection.flatMap { snapshots.indices.contains($0) ? snapshots[$0] : nil } ?? snapshots.last
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: selection.map { "Net worth · review \($0 + 1) of \(snapshots.count)" } ?? "Net worth")
                    .font(.subheadline).foregroundStyle(Lumen.secondaryInk)
                LumenMoneyText(money: LumenLabText.money(shown?.net ?? 0), size: .hero)
                    .environment(\.amountsHidden, preset == .hidden)
                LumenLabHemMark(
                    plan: LumenLabHemPlan(snapshots: snapshots, hidden: preset == .hidden, selection: selection)
                )
                .lumenLabScrub(count: snapshots.count, selection: $selection)
                .padding(.top, 12)
                HStack {
                    Text(verbatim: preset == .hidden ? "Assets" : "Assets \(amount(shown?.assets))")
                    Spacer()
                    Text(verbatim: preset == .hidden ? "Liabilities" : "Liabilities \(amount(shown?.liabilities))")
                }
                .font(.caption).foregroundStyle(Lumen.secondaryInk)
            }
        }

        private func amount(_ value: Double?) -> String {
            (value ?? 0).formatted(.currency(code: "EUR").precision(.fractionLength(0)))
        }
    }
#endif
