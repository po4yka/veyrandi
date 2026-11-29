#if os(iOS) && DEBUG
    import SwiftUI

    struct LumenLabHemPlan: Equatable, Sendable {
        let snapshots: [LumenLabSnapshot]
        var hidden = false
        var selection: Int?
        var missing: Set<Int> = []

        var nets: [Double] { snapshots.map(\.net) }
        var complete: [LumenLabSnapshot] { snapshots.indices.filter { !missing.contains($0) }.map { snapshots[$0] } }

        var resting: LumenLabHemPlan {
            var plan = self
            plan.selection = nil
            return plan
        }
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
        case pair
        case gap
        case smallDebt
        case long

        var title: String {
            switch self {
            case .growth: "Fast growth"
            case .slow: "Slow change"
            case .negative: "Negative net worth"
            case .single: "One snapshot"
            case .hidden: "Hidden amounts"
            case .pair: "Two snapshots"
            case .gap: "Incomplete snapshot"
            case .smallDebt: "Small liabilities"
            case .long: "60 snapshots"
            }
        }

        var snapshots: [LumenLabSnapshot] {
            switch self {
            case .growth, .hidden, .gap:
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
            case .pair:
                [
                    LumenLabSnapshot(assets: 21000, liabilities: 9000),
                    LumenLabSnapshot(assets: 23400, liabilities: 8600),
                ]
            case .smallDebt:
                zip([21.0, 22.4, 24.9, 27.0, 30.1, 34.6], [0.5, 0.4, 0.4, 0.3, 0.3, 0.2])
                    .map { LumenLabSnapshot(assets: $0 * 1000, liabilities: $1 * 1000) }
            case .long:
                (0..<60).map { month in
                    let step = Double(month)
                    return LumenLabSnapshot(
                        assets: (9 + 0.42 * step + 1.6 * sin(step * 0.45)) * 1000,
                        liabilities: (14 - 0.16 * step) * 1000)
                }
            }
        }

        var missing: Set<Int> { self == .gap ? [5] : [] }

        var mood: LumenLabMood {
            self == .hidden ? .neutral : LumenLabHem.mood(net: snapshots.last?.net)
        }
    }

    struct LumenLabHemHero: View {
        let preset: LumenLabHemPreset
        @State private var variant =
            LumenLabHemVariant(rawValue: LumenLabLaunch.value("-lumen-lab-hem") ?? "") ?? .sheet
        @State private var band =
            LumenLabLaunch.value("-lumen-lab-hem-band").flatMap(Double.init) ?? LumenLabHemBand.limit

        var body: some View {
            VStack(alignment: .leading, spacing: 20) {
                Group {
                    if variant == .prototype {
                        LumenLabHemFirst(preset: preset)
                    } else {
                        LumenLabHemLead(preset: preset, variant: variant)
                    }
                }
                .id(preset)
                .environment(\.lumenLabHemBand, band)
                Picker(selection: $variant) {
                    ForEach(LumenLabHemVariant.allCases, id: \.self) { Text(verbatim: $0.title).tag($0) }
                } label: {
                    Text(verbatim: "Variant")
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("lumenLab.hem.variant")
                if variant != .prototype { LumenLabHemBandControl(band: $band) }
            }
        }
    }

    private struct LumenLabHemBandControl: View {
        @Binding var band: Double
        @Environment(\.lumenLabTilt) private var tilt

        var body: some View {
            if tilt != nil {
                VStack(alignment: .leading, spacing: 4) {
                    Slider(value: $band, in: LumenLabHemBand.range) { Text(verbatim: "Band strength") }
                        .accessibilityIdentifier("lumenLab.hem.band")
                    Text(verbatim: "Band strength \(Int((band * 100).rounded())) % of a thread")
                        .font(.footnote).foregroundStyle(Lumen.secondaryInk)
                }
            }
        }
    }

    struct LumenLabHemFirst: View {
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
                    Text(verbatim: preset == .hidden ? "Assets" : "Assets \(LumenLabHemLead.amount(shown?.assets))")
                    Spacer()
                    Text(
                        verbatim: preset == .hidden
                            ? "Liabilities" : "Liabilities \(LumenLabHemLead.amount(shown?.liabilities))")
                }
                .font(.caption).foregroundStyle(Lumen.secondaryInk)
            }
        }
    }

    struct LumenLabHemLead: View {
        let preset: LumenLabHemPreset
        let variant: LumenLabHemVariant
        @State private var selection: Int?

        private var hidden: Bool { preset == .hidden }

        static func amount(_ value: Double?) -> String {
            (value ?? 0).formatted(.currency(code: "EUR").precision(.fractionLength(0)))
        }

        private func shown(_ plan: LumenLabHemPlan) -> LumenLabSnapshot? {
            if let selection, plan.snapshots.indices.contains(selection), !plan.missing.contains(selection) {
                return plan.snapshots[selection]
            }
            return plan.complete.last
        }

        var body: some View {
            let plan = LumenLabHemPlan(
                snapshots: preset.snapshots, hidden: hidden, selection: selection, missing: preset.missing)
            let shown = shown(plan)
            let assets = "Assets \(Self.amount(shown?.assets))"
            let liabilities = "Liabilities \(Self.amount(shown?.liabilities))"
            VStack(alignment: .leading, spacing: 4) {
                Text(
                    verbatim: selection.map { "Net worth · review \($0 + 1) of \(plan.snapshots.count)" } ?? "Net worth"
                )
                .font(.subheadline).foregroundStyle(Lumen.secondaryInk)
                LumenMoneyText(money: LumenLabText.money(shown?.net ?? 0), size: .hero)
                    .environment(\.amountsHidden, hidden)
                Group {
                    if !hidden {
                        Text(verbatim: variant.owedBelow ? assets : "\(assets) · \(liabilities)")
                            .padding(.top, 8)
                    }
                    LumenLabHemCurtain(plan: plan, variant: variant)
                        .lumenLabScrub(count: plan.snapshots.count, selection: $selection)
                        .accessibilityElement()
                        .accessibilityLabel(Text(verbatim: "Net worth history"))
                        .accessibilityValue(Text(verbatim: spoken(plan, shown)))
                        .accessibilityAdjustableAction { step(plan, $0) }
                    if variant.owedBelow, !hidden { Text(verbatim: liabilities) }
                }
                .font(.caption).foregroundStyle(Lumen.secondaryInk)
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }

        private func spoken(_ plan: LumenLabHemPlan, _ shown: LumenLabSnapshot?) -> String {
            guard !hidden, let shown else { return hidden ? "Amounts hidden" : "No snapshot" }
            let place = selection ?? plan.snapshots.count - 1
            return "Review \(place + 1) of \(plan.snapshots.count): net worth \(Self.amount(shown.net)), "
                + "assets \(Self.amount(shown.assets)), liabilities \(Self.amount(shown.liabilities))"
        }

        private func step(_ plan: LumenLabHemPlan, _ direction: AccessibilityAdjustmentDirection) {
            let last = plan.snapshots.count - 1
            guard last >= 0 else { return }
            let place = selection ?? last
            selection = min(max(place + (direction == .increment ? 1 : -1), 0), last)
        }
    }
#endif
