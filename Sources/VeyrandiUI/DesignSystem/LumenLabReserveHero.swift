#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiCore

    extension LumenLabReserveVariant {
        static var launched: LumenLabReserveVariant {
            LumenLabLaunch.value("-lumen-lab-variant").flatMap(LumenLabReserveVariant.init) ?? .wedge
        }

        static var band: Double {
            LumenLabLaunch.value("-lumen-lab-band-limit").flatMap(Double.init) ?? LumenLabReserveBand.chosen
        }

        var title: String {
            switch self {
            case .prototype: "First"
            case .glow: "Glow"
            case .strata: "Strata"
            case .wedge: "Wedge"
            case .carry: "Carry"
            }
        }

        var note: String {
            switch self {
            case .prototype:
                "The first prototype: one ink color, 24 tracks, and the even pace as a line across the block."
            case .glow: "Axis: the paint. A lit thread has the colors of the pace state. A spent thread is a track."
            case .strata:
                "Axis: what the color states. A spent thread keeps the color of the category that took its part."
            case .wedge:
                "Axis: the tracks. A track stays only while the even pace keeps it. The bundle narrows to the last day."
            case .carry:
                "Axis: the light after today. A lit thread goes on in a quiet form while the even pace keeps it."
            }
        }
    }

    struct LumenLabReserveAnchor: Layout {
        let fraction: CGFloat

        func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
            let height = subviews.map { $0.sizeThatFits(.unspecified).height }.max() ?? 0
            return CGSize(width: proposal.width ?? 0, height: height)
        }

        func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
            for subview in subviews {
                let size = subview.sizeThatFits(.unspecified)
                let middle = bounds.minX + bounds.width * fraction - size.width / 2
                let start = min(max(middle, bounds.minX), max(bounds.maxX - size.width, bounds.minX))
                subview.place(at: CGPoint(x: start, y: bounds.minY), proposal: .unspecified)
            }
        }
    }

    struct LumenLabReserveHero: View {
        let preset: LumenLabReservePreset
        @State private var selection: Int?
        @State private var variant = LumenLabReserveVariant.launched
        @State private var band = LumenLabReserveVariant.band
        @State private var flow = LumenLabLaunch.value("-lumen-lab-edge") != "steps"
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            let reserve = preset.reserve
            let day = selection.flatMap { $0 < reserve.elapsed ? $0 : nil }
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: caption(reserve, day: day)).font(.subheadline).foregroundStyle(Lumen.secondaryInk)
                figure(reserve, day: day)
                mark(reserve, day: day).padding(.top, 12)
                axis(reserve, day: day).font(.caption).foregroundStyle(Lumen.secondaryInk)
                picker.padding(.top, 20)
            }
            .onChange(of: preset) { selection = nil }
            .onChange(of: variant) { selection = nil }
        }

        private func caption(_ reserve: LumenLabReserve, day: Int?) -> String {
            guard reserve.hasData else { return "Budget · September" }
            if preset == .incomplete { return "Incomplete · September" }
            if let day { return "Left on \(day + 1) Sep" }
            return reserve.remaining < 0 ? "Over the limit · September" : "Left · September"
        }

        @ViewBuilder private func figure(_ reserve: LumenLabReserve, day: Int?) -> some View {
            switch preset {
            case .empty:
                Text(verbatim: "No budget for this period").font(.title2.weight(.semibold))
                Button {
                    selection = nil
                } label: {
                    Text(verbatim: "Set a budget")
                }
                .buttonStyle(.bordered)
            case .incomplete:
                Text(verbatim: "Budget source inputs are incomplete.").font(.title3.weight(.semibold))
            default:
                LumenMoneyText(
                    money: LumenLabText.money(reserve.limit - (day.map { reserve.spent[$0] } ?? reserve.total)),
                    size: .hero
                )
                .environment(\.amountsHidden, preset == .hidden)
            }
        }

        private func mark(_ reserve: LumenLabReserve, day: Int?) -> some View {
            Group {
                if variant == .prototype {
                    LumenLabReserveMark(plan: preset.plan(cut: selection))
                        .lumenLabScrub(count: max(reserve.elapsed, 1), selection: $selection)
                } else {
                    LumenLabReserveLightMark(plan: preset.plan(cut: day), variant: variant, flow: flow)
                        .environment(\.lumenLabReserveBand, band)
                        .lumenLabScrub(count: max(reserve.days, 1), selection: $selection)
                }
            }
            .accessibilityElement()
            .accessibilityLabel(Text(verbatim: "Budget reserve"))
            .accessibilityValue(Text(verbatim: spoken(reserve, day: day)))
            .accessibilityAdjustableAction { step($0, reserve) }
        }

        private func spoken(_ reserve: LumenLabReserve, day: Int?) -> String {
            guard reserve.hasData else { return "No budget" }
            if preset == .hidden { return "Amounts are hidden. Day \(reserve.elapsed) of \(reserve.days)" }
            if preset == .incomplete { return "Incomplete" }
            let spent = day.map { reserve.spent[$0] } ?? reserve.total
            let when = day.map { "on day \($0 + 1)" } ?? "today, day \(reserve.elapsed) of \(reserve.days)"
            if spent > reserve.limit { return "Over the limit \(when)" }
            let parts = "\(reserve.lit(spent: spent)) of \(LumenLabThread.count) parts of the limit remain \(when)"
            guard day == nil else { return parts }
            if reserve.ahead > 0 { return parts + ", \(reserve.ahead) parts above the even pace" }
            return parts + (reserve.ahead < 0 ? ", \(-reserve.ahead) parts below the even pace" : ", on the even pace")
        }

        private func step(_ direction: AccessibilityAdjustmentDirection, _ reserve: LumenLabReserve) {
            guard reserve.elapsed > 0 else { return }
            let last = reserve.elapsed - 1
            let now = min(selection ?? last, last)
            switch direction {
            case .increment: selection = now >= last ? nil : now + 1
            case .decrement: selection = max(now - 1, 0)
            @unknown default: break
            }
        }

        @ViewBuilder private func axis(_ reserve: LumenLabReserve, day: Int?) -> some View {
            let fraction = CGFloat(reserve.elapsed) / CGFloat(max(reserve.days, 1))
            let today = reserve.hasData ? "Day \(reserve.elapsed) of \(reserve.days)" : "No budget"
            if let day {
                readout(reserve, day)
            } else if textSize.isAccessibilitySize {
                Text(verbatim: "\(today) · 1 Sep to \(reserve.days) Sep")
            } else if variant == .prototype || !reserve.hasData {
                HStack {
                    Text(verbatim: "1 Sep")
                    Spacer()
                    Text(verbatim: today)
                    Spacer()
                    Text(verbatim: "\(reserve.days) Sep")
                }
            } else {
                ZStack(alignment: .top) {
                    HStack {
                        Text(verbatim: "1 Sep").opacity(fraction < 0.3 ? 0 : 1)
                        Spacer()
                        Text(verbatim: "\(reserve.days) Sep").opacity(fraction > 0.72 ? 0 : 1)
                    }
                    LumenLabReserveAnchor(fraction: fraction) {
                        Text(verbatim: today).foregroundStyle(Color.primary)
                    }
                }
            }
        }

        private func readout(_ reserve: LumenLabReserve, _ day: Int) -> some View {
            let spent = reserve.spent[day] - (day > 0 ? reserve.spent[day - 1] : 0)
            let parts = preset.parts[day]
            let kind = parts.indices.max { parts[$0] < parts[$1] }
            return HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(verbatim: "\(day + 1) Sep · spent")
                LumenMoneyText(money: LumenLabText.money(spent), size: .row)
                    .environment(\.amountsHidden, preset == .hidden)
                if variant.strata, let kind, parts[kind] > 0 {
                    Text(verbatim: "· \(LumenLabReservePreset.names[kind])")
                }
            }
        }

        private var picker: some View {
            VStack(alignment: .leading, spacing: 8) {
                Picker(selection: $variant) {
                    ForEach(LumenLabReserveVariant.allCases, id: \.self) { Text(verbatim: $0.title).tag($0) }
                } label: {
                    Text(verbatim: "Variant")
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("lumenLab.reserve.variant")
                Text(verbatim: variant.note).font(.footnote).foregroundStyle(Lumen.secondaryInk)
                if variant != .prototype {
                    Picker(selection: $flow) {
                        Text(verbatim: "Thread edge").tag(true)
                        Text(verbatim: "Step edge").tag(false)
                    } label: {
                        Text(verbatim: "Edge")
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("lumenLab.reserve.edge")
                    Slider(value: $band, in: LumenLabReserveBand.limits) { Text(verbatim: "Band strength") }
                        .accessibilityIdentifier("lumenLab.reserve.band")
                    Text(verbatim: "Band strength \(Int((band * 100).rounded())) %, with a tilt")
                        .font(.footnote).foregroundStyle(Lumen.secondaryInk)
                }
            }
            .lumenCard()
        }
    }
#endif
