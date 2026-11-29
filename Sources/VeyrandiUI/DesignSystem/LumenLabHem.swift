#if os(iOS) && DEBUG
    import SwiftUI

    struct LumenLabHemPlan: Equatable, Sendable {
        let snapshots: [LumenLabSnapshot]
        var hidden = false
        var selection: Int?
        var missing: Set<Int> = []

        var complete: [LumenLabSnapshot] { snapshots.indices.filter { !missing.contains($0) }.map { snapshots[$0] } }

        var resting: LumenLabHemPlan {
            var plan = self
            plan.selection = nil
            return plan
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

        var mood: LumenHeroMood {
            self == .hidden ? .neutral : LumenLabHem.mood(net: snapshots.last?.net)
        }
    }

    enum LumenLabHemRange: String, CaseIterable, Sendable {
        case recent
        case all

        static let months = 3

        var title: String {
            switch self {
            case .recent: "\(Self.months) months"
            case .all: "All"
            }
        }

        func first(of count: Int) -> Int {
            self == .recent ? max(count - Self.months, 0) : 0
        }
    }

    struct LumenLabHemRangeControl: View {
        let count: Int
        @Binding var range: LumenLabHemRange

        var body: some View {
            if count > LumenLabHemRange.months {
                Picker(selection: $range) {
                    ForEach(LumenLabHemRange.allCases, id: \.self) { Text(verbatim: $0.title).tag($0) }
                } label: {
                    Text(verbatim: "Net worth history range")
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("lumenLab.hem.range")
            }
        }
    }

    struct LumenLabHemHero: View {
        let preset: LumenLabHemPreset
        @State private var band =
            LumenLabLaunch.value("-lumen-lab-hem-band").flatMap(Double.init) ?? LumenHeroBand.limit
        @State private var range = LumenLabHemRange(rawValue: LumenLabLaunch.value("-lumen-lab-range") ?? "") ?? .all

        var body: some View {
            VStack(alignment: .leading, spacing: 20) {
                LumenLabHemLead(preset: preset, range: range)
                    .id(preset)
                    .environment(\.lumenLabHemBand, band)
                LumenLabHemRangeControl(count: preset.snapshots.count, range: $range)
                LumenLabHemBandControl(band: $band)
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

    struct LumenLabHemLead: View {
        let preset: LumenLabHemPreset
        var range = LumenLabHemRange.all
        @State private var selection: Int?
        @GestureState private var touch: CGPoint?
        @State private var held = false
        @Environment(\.lumenOpticsLight) private var light
        @Environment(\.lumenOpticsResponses) private var responses

        private var hidden: Bool { preset == .hidden }

        static func amount(_ value: Double?, exact: Bool = false) -> String {
            (value ?? 0).formatted(.currency(code: "EUR").precision(.fractionLength(exact ? 2 : 0)))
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
            let first = range.first(of: plan.snapshots.count)
            let shown = shown(plan)
            let local = Binding<Int?> {
                selection.map { $0 - first }
            } set: {
                selection = $0.map { $0 + first }
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(
                    verbatim: selection.map { "Net worth · review \($0 + 1) of \(plan.snapshots.count)" } ?? "Net worth"
                )
                .font(.subheadline).foregroundStyle(Lumen.secondaryInk)
                LumenMoneyText(money: LumenLabText.money(shown?.net ?? 0), size: .hero)
                    .environment(\.amountsHidden, hidden)
                Group {
                    if !hidden {
                        Text(verbatim: "Assets \(Self.amount(shown?.assets, exact: held))").padding(.top, 8)
                    }
                    LumenLabHemCurtain(plan: plan, first: first)
                        .lumenLabScrub(count: plan.snapshots.count - first, selection: local)
                        .simultaneousGesture(
                            DragGesture(minimumDistance: 0, coordinateSpace: .named(LumenOpticsLight.space))
                                .updating($touch) { value, state, _ in state = state ?? value.startLocation }
                        )
                        .simultaneousGesture(
                            LongPressGesture(minimumDuration: Motion.seconds(Motion.medium)).onEnded { _ in held = true
                            }
                        )
                        .accessibilityElement()
                        .accessibilityLabel(Text(verbatim: "Net worth history"))
                        .accessibilityValue(Text(verbatim: spoken(plan, shown)))
                        .accessibilityAdjustableAction { step(plan, first, $0) }
                    if !hidden {
                        Text(verbatim: "Liabilities \(Self.amount(shown?.liabilities, exact: held))")
                    }
                }
                .font(.caption).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .onChange(of: range) { _, _ in selection = nil }
            .onChange(of: touch) { _, new in
                if new == nil { held = false }
            }
            .onChange(of: held) { _, new in
                guard new, let touch, let light else { return }
                responses?.touched(at: SIMD2(touch.x + light.inset.x, touch.y + light.inset.y))
            }
            .nativeResultHaptic(.impact(flexibility: .soft, intensity: 0.5), when: held)
        }

        private func spoken(_ plan: LumenLabHemPlan, _ shown: LumenLabSnapshot?) -> String {
            guard !hidden, let shown else { return hidden ? "Amounts hidden" : "No snapshot" }
            let place = selection ?? plan.snapshots.count - 1
            return "Review \(place + 1) of \(plan.snapshots.count): net worth \(Self.amount(shown.net)), "
                + "assets \(Self.amount(shown.assets)), liabilities \(Self.amount(shown.liabilities))"
        }

        private func step(_ plan: LumenLabHemPlan, _ first: Int, _ direction: AccessibilityAdjustmentDirection) {
            let last = plan.snapshots.count - 1
            guard last >= 0 else { return }
            let place = selection ?? last
            selection = min(max(place + (direction == .increment ? 1 : -1), first), last)
        }
    }
#endif
