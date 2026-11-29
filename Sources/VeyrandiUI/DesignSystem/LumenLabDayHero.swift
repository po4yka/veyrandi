#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiCore

    extension LumenLabDayVariant {
        static var launched: LumenLabDayVariant {
            LumenLabLaunch.value("-lumen-lab-variant").flatMap(LumenLabDayVariant.init) ?? .fringe
        }

        var title: String {
            switch self {
            case .prototype: "First"
            case .fringe: "Fringe"
            case .pulse: "Pulse"
            case .course: "Course"
            case .loom: "Loom"
            }
        }

        var note: String {
            switch self {
            case .prototype: "The first prototype: a hairline, ink ticks to one linear scale, and a slot for today."
            case .fringe: "Axis: the paint and the scale. One thread is the period. A day of spending hangs from it."
            case .pulse: "Axis: the stroke. One thread goes through each day. Spending bends it down, income up."
            case .course: "Axis: what the thread states. Its height is the difference of the period to that day."
            case .loom: "Axis: the calendar. One thread is one week. A knot is a day, and its area is the spending."
            }
        }
    }

    extension LumenLabDayPreset {
        var title: String {
            switch self {
            case .usual: "Usual month"
            case .largeDay: "One large day"
            case .over: "Over the income"
            case .firstDays: "First days"
            case .long: "A year"
            case .empty: "No records"
            }
        }

        var period: String { self == .long ? "2026" : "September" }

        func label(_ slot: LumenLabDaySlot) -> String {
            if slot.days.count == 1 { return "\(slot.days.lowerBound + 1) Sep" }
            return "Days \(slot.days.lowerBound + 1) to \(slot.days.upperBound)"
        }
    }

    struct LumenLabDayUnit: View {
        let preset: LumenLabDayPreset
        let variant: LumenLabDayVariant
        var hidden = false
        var summary = true
        var loop = false
        @Binding var selection: Int?
        @State private var extent = CGSize.zero
        @GestureState private var lens: CGPoint?
        @Environment(\.nativePalette) private var palette
        @Environment(\.layoutDirection) private var direction

        var body: some View {
            let days = preset.days
            let chosen = selection.flatMap { $0 < days.reached ? $0 : nil }
            VStack(alignment: .leading, spacing: 10) {
                if summary { lead(days, chosen) }
                if variant == .loom, days.rows != nil { weekdays }
                mark(days, chosen)
                if let slot = (0..<days.reached).first(where: days.breaks), !hidden, chosen == nil,
                    variant == .fringe || variant == .pulse
                {
                    LumenLabReserveAnchor(fraction: (CGFloat(slot) + 0.5) / CGFloat(days.slots.count)) {
                        Text(verbatim: "\(Int(days.slots[slot].spent)) €")
                    }
                    .font(.caption2).foregroundStyle(Lumen.secondaryInk)
                }
            }
        }

        @ViewBuilder private func lead(_ days: LumenLabDays, _ chosen: Int?) -> some View {
            if !days.hasRecords {
                Text(verbatim: "No records in \(preset.period)").font(.headline)
            } else {
                let slot = chosen.map { days.slots[$0] }
                VStack(alignment: .leading, spacing: 6) {
                    Text(verbatim: slot.map(preset.label) ?? preset.period)
                        .font(.subheadline).foregroundStyle(chosen == nil ? Lumen.secondaryInk : Color.primary)
                    HStack(alignment: .firstTextBaseline, spacing: 16) {
                        figure("Income", slot?.income ?? days.income)
                        figure("Expense", slot?.spent ?? days.spent)
                        figure("Difference", (slot?.income ?? days.income) - (slot?.spent ?? days.spent), signed: true)
                    }
                }
            }
        }

        private func figure(_ name: String, _ amount: Double, signed: Bool = false) -> some View {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: name).font(.caption).foregroundStyle(Lumen.secondaryInk)
                LumenMoneyText(money: LumenLabText.money(amount), size: .row, signed: signed)
                    .environment(\.amountsHidden, hidden)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }

        private var weekdays: some View {
            HStack(spacing: 0) {
                ForEach(Array(["M", "T", "W", "T", "F", "S", "S"].enumerated()), id: \.offset) { _, name in
                    Text(verbatim: name).frame(maxWidth: .infinity)
                }
            }
            .font(.caption2).foregroundStyle(Lumen.secondaryInk).accessibilityHidden(true)
        }

        private func mark(_ days: LumenLabDays, _ chosen: Int?) -> some View {
            Group {
                if variant == .prototype {
                    LumenLabDayMark(
                        plan: LumenLabDayPlan(
                            spent: days.slots.map(\.spent), income: days.slots.map(\.income),
                            today: days.todaySlot ?? days.slots.count - 1, hidden: hidden, selection: chosen))
                } else {
                    let scene = LumenLabDayScene(
                        days: days, variant: variant, hidden: hidden, selection: chosen, loop: loop,
                        kinds: LumenLabSpectrumGroup.sample(palette).map(\.color),
                        mood: days.mood.lumen.arc(tint: Lumen.tint(palette)))
                    LumenLabMark(model: scene, height: scene.height) { scene, frame, context, size in
                        LumenLabDayPaint.draw(scene, frame, &context, size)
                    }
                }
            }
            .scrubLens(at: lens)
            .contentShape(.rect)
            .onGeometryChange(for: CGSize.self) {
                $0.size
            } action: {
                extent = $0
            }
            .gesture(
                SpatialTapGesture().onEnded {
                    let slot = hit($0.location, days)
                    selection = slot == selection ? nil : slot
                }
            )
            .gesture(
                DragGesture(minimumDistance: 12)
                    .updating($lens) { value, state, _ in state = value.location }
                    .onChanged { selection = hit($0.location, days) }
            )
            .nativeScrubHaptic(selection)
            .accessibilityElement()
            .accessibilityLabel(Text(verbatim: "Days of \(preset.period)"))
            .accessibilityValue(Text(verbatim: spoken(days, chosen)))
            .accessibilityAdjustableAction { direction in
                selection = days.step(from: chosen, forward: direction == .increment)
            }
            .accessibilityIdentifier("lumenLab.dayLine.mark")
        }

        private func hit(_ location: CGPoint, _ days: LumenLabDays) -> Int? {
            guard extent.width > 0, extent.height > 0 else { return nil }
            let part = min(max(location.x / extent.width, 0), 1)
            let place = direction == .rightToLeft ? 1 - part : part
            let slot =
                variant == .loom
                ? days.slot(atColumn: place, row: min(max(location.y / extent.height, 0), 1)) : days.slot(at: place)
            return days.nearest(slot)
        }

        private func spoken(_ days: LumenLabDays, _ chosen: Int?) -> String {
            guard days.hasRecords else { return "No records" }
            let slot = chosen.map { days.slots[$0] }
            let name = slot.map(preset.label) ?? "The whole period"
            guard !hidden else { return "\(name). Amounts are hidden" }
            let income = Int(slot?.income ?? days.income)
            return "\(name). Income \(income) euros, expense \(Int(slot?.spent ?? days.spent)) euros"
        }
    }

    struct LumenLabDayLineHero: View {
        let preset: LumenLabDayPreset
        var hidden = false
        @State private var variant = LumenLabDayVariant.launched
        @State private var selection = LumenLabLaunch.value("-lumen-lab-day").flatMap { Int($0) }
        @State private var filters = LumenLabLaunch.value("-lumen-lab-tap") != "scroll"
        @State private var mirrored = ProcessInfo.processInfo.arguments.contains("-lumen-lab-rtl")
        @State private var loop = ProcessInfo.processInfo.arguments.contains("-lumen-lab-day-loop")

        var body: some View {
            if ProcessInfo.processInfo.arguments.contains("-lumen-lab-board") {
                board
            } else {
                page
            }
        }

        private var board: some View {
            VStack(alignment: .leading, spacing: 22) {
                ForEach(LumenLabDayPreset.allCases, id: \.self) { preset in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(verbatim: "\(variant.title) · \(preset.title)")
                            .font(.caption2).foregroundStyle(Lumen.secondaryInk)
                        LumenLabDayUnit(
                            preset: preset, variant: variant, hidden: hidden, summary: false, selection: .constant(nil))
                    }
                }
            }
            .environment(\.layoutDirection, mirrored ? .rightToLeft : .leftToRight)
        }

        private var page: some View {
            let days = preset.days
            return ScrollViewReader { reader in
                VStack(alignment: .leading, spacing: 12) {
                    LumenLabDayUnit(preset: preset, variant: variant, hidden: hidden, loop: loop, selection: $selection)
                        .environment(\.layoutDirection, mirrored ? .rightToLeft : .leftToRight)
                    if !days.hasRecords {
                        Button {
                            selection = nil
                        } label: {
                            Text(verbatim: "Add a record")
                        }
                        .buttonStyle(.bordered)
                    }
                    picker.padding(.top, 8)
                    rows(days)
                }
                .onChange(of: selection) { _, slot in
                    guard let slot, !filters else { return }
                    withAnimation(Motion.settle()) { reader.scrollTo(slot, anchor: .center) }
                }
                .onChange(of: preset) { selection = nil }
                .onChange(of: variant) { selection = nil }
            }
        }

        @ViewBuilder private func rows(_ days: LumenLabDays) -> some View {
            let chosen = selection.flatMap { $0 < days.reached ? $0 : nil }
            if filters, let chosen {
                Button {
                    selection = nil
                } label: {
                    Label {
                        Text(verbatim: preset.label(days.slots[chosen]))
                    } icon: {
                        Image(systemName: "xmark")
                    }
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("lumenLab.dayLine.clear")
            }
            ForEach((0..<days.reached).reversed(), id: \.self) { slot in
                if days.slots[slot].records, !filters || chosen == nil || chosen == slot {
                    HStack {
                        Text(verbatim: preset.label(days.slots[slot])).font(.subheadline)
                        Spacer()
                        if days.slots[slot].income > 0 {
                            LumenMoneyText(money: LumenLabText.money(days.slots[slot].income), size: .row, signed: true)
                        }
                        if days.slots[slot].spent > 0 {
                            LumenMoneyText(money: LumenLabText.money(-days.slots[slot].spent), size: .row, signed: true)
                        }
                    }
                    .environment(\.amountsHidden, hidden)
                    .lumenCard()
                    .id(slot)
                }
            }
        }

        private var picker: some View {
            VStack(alignment: .leading, spacing: 8) {
                Picker(selection: $variant) {
                    ForEach(LumenLabDayVariant.allCases, id: \.self) { Text(verbatim: $0.title).tag($0) }
                } label: {
                    Text(verbatim: "Variant")
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("lumenLab.dayLine.variant")
                Text(verbatim: variant.note).font(.footnote).foregroundStyle(Lumen.secondaryInk)
                Picker(selection: $filters) {
                    Text(verbatim: "A tap filters the list").tag(true)
                    Text(verbatim: "A tap scrolls the list").tag(false)
                } label: {
                    Text(verbatim: "Tap")
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("lumenLab.dayLine.tap")
                Toggle(isOn: $mirrored) { Text(verbatim: "Right to left") }
                Toggle(isOn: $loop) { Text(verbatim: "Running light (not selected)") }
            }
            .lumenCard()
        }
    }
#endif
