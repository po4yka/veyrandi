#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeSubscriptionTimeScale {
        static let inset: CGFloat = 6
        let window: FinancialDateRange

        var months: [FinancialDate] {
            let days = window.start.days(to: window.end)
            return (1...max(1, days)).compactMap { window.start.addingDaysIfInRange($0) }.filter { $0.day == 1 }
        }

        func position(_ day: FinancialDate, width: CGFloat) -> CGFloat {
            let share = CGFloat(window.start.days(to: day)) / CGFloat(max(1, window.start.days(to: window.end)))
            return Self.inset + (width - 2 * Self.inset) * share
        }
    }

    struct NativeSubscriptionTimelineSection: View {
        let model: NativeSubscriptionReviewModel
        let names: NativeSubscriptionNames
        let accounts: [Account]
        let route: (EntityID<Subscription>) -> ShellRoute
        @Environment(ShellState.self) private var shell
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            Section {
                if model.lanes.isEmpty {
                    Text.shell("Nothing to decide in the next 60 days.")
                } else {
                    timeline
                }
            } header: {
                if !model.lanes.isEmpty { Text.shell("Next 60 days") }
            }
        }

        private var legend: some View {
            HStack(spacing: 12) {
                HStack(spacing: 4) {
                    NativeSubscriptionChargeDot()
                    Text.shell("Charge")
                }
                HStack(spacing: 4) {
                    NativeSubscriptionReminderBell()
                    Text.shell("Reminders")
                }
            }
            .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
            .accessibilityHidden(true)
        }

        private var timeline: some View {
            let scale = NativeSubscriptionTimeScale(window: model.window)
            return VStack(alignment: .leading, spacing: 16) {
                if !textSize.isAccessibilitySize {
                    legend
                    NativeSubscriptionTimeAxis(scale: scale)
                }
                ForEach(model.lanes) { lane in
                    Button {
                        shell.open(route(lane.id))
                    } label: {
                        NativeSubscriptionLaneRow(
                            lane: lane, name: names.name(lane.name), scale: scale, accounts: accounts)
                    }
                    .buttonStyle(.lumenRowPress)
                    .accessibilityIdentifier("native.subscription.timeline.\(lane.id.rawValue.uuidString)")
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.vertical, 8)
        }
    }

    private struct NativeSubscriptionChargeDot: View {
        @NativeSubscriptionPaint private var paint

        var body: some View { Circle().fill(paint.ink).frame(width: 6, height: 6) }
    }

    private struct NativeSubscriptionReminderBell: View {
        var body: some View { Image(systemName: "bell.fill").imageScale(.small) }
    }

    private struct NativeSubscriptionTimeAxis: View {
        let scale: NativeSubscriptionTimeScale
        @Environment(\.locale) private var locale
        @ScaledMetric(relativeTo: .caption) private var room: CGFloat = 44

        var body: some View {
            Text(verbatim: " ").frame(maxWidth: .infinity)
                .overlay {
                    GeometryReader { proxy in
                        let months = scale.months.map { ($0, scale.position($0, width: proxy.size.width)) }
                        ZStack(alignment: .leading) {
                            if months.first.map({ $0.1 > room * 1.6 }) ?? true {
                                label(scale.window.start, .dateTime.day().month(.abbreviated), at: 0)
                            }
                            ForEach(months.filter { $0.1 + room < proxy.size.width }, id: \.0) { month, position in
                                label(month, .dateTime.month(.abbreviated), at: position + 4)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .font(Font.allo(.caption)).foregroundStyle(Lumen.secondaryInk)
                .background { NativeSubscriptionMonthRules(scale: scale) }
                .accessibilityHidden(true)
        }

        @ViewBuilder private func label(
            _ day: FinancialDate, _ style: Date.FormatStyle, at position: CGFloat
        ) -> some View {
            if let date = NativeFinancialDay.display(day) {
                Text(verbatim: date.formatted(style.shown(in: locale))).fixedSize().padding(.leading, position)
            }
        }
    }

    private struct NativeSubscriptionMonthRules: View {
        let scale: NativeSubscriptionTimeScale
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var scheme
        @Environment(\.layoutDirection) private var direction

        var body: some View {
            let color = OverviewColors(palette: palette).ink.opacity(NativeChartStyle.trackOpacity(scheme))
            Canvas { context, size in
                for month in scale.months {
                    let line = CGRect(
                        x: scale.position(month, width: size.width), y: 0, width: NativeChartStyle.ruleWidth,
                        height: size.height)
                    context.fill(Path(line), with: .color(color))
                }
            }
            .drawnFromLeading(direction)
            .accessibilityHidden(true)
        }
    }

    private struct NativeSubscriptionLaneRow: View {
        let lane: NativeSubscriptionLane
        let name: String
        let scale: NativeSubscriptionTimeScale
        let accounts: [Account]
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dynamicTypeSize) private var textSize
        @NativeSubscriptionPaint private var paint
        @Figures private var figures

        private var text: NativeSubscriptionReviewText { .init(locale: locale, hidden: hidden, figures: figures) }

        var body: some View {
            VStack(alignment: .leading, spacing: 4) {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        title.fixedSize()
                        Spacer(minLength: 0)
                        dates.fixedSize()
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        title.fixedSize()
                        dates.fixedSize()
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        title.fixedSize(horizontal: false, vertical: true)
                        charges
                        reminders
                    }
                }
                if !textSize.isAccessibilitySize { NativeSubscriptionLaneMarks(lane: lane, scale: scale) }
                ForEach(Array(lane.decisions.enumerated()), id: \.offset) { _, point in decision(point) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
            .accessibilityElement(children: .combine)
        }

        private var title: some View {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(verbatim: name).font(Font.allo(.body, weight: .medium))
                Image(systemName: "chevron.forward").font(Font.allo(.footnote, weight: .medium))
                    .foregroundStyle(Lumen.secondaryInk).accessibilityHidden(true)
            }
        }

        private var dates: some View {
            HStack(spacing: 12) {
                charges
                reminders
            }
        }

        private var charges: some View {
            days(lane.charges, "Charge on \(text.days(lane.charges))") { NativeSubscriptionChargeDot() }
        }

        private var reminders: some View {
            days(lane.reminders, "Remind on \(text.days(lane.reminders))") { NativeSubscriptionReminderBell() }
        }

        @ViewBuilder private func days(
            _ days: [FinancialDate], _ label: LocalizedStringKey, @ViewBuilder mark: () -> some View
        ) -> some View {
            if !days.isEmpty {
                HStack(spacing: 4) {
                    if textSize.isAccessibilitySize {
                        Text.shell(label)
                    } else {
                        mark()
                        Text(verbatim: text.days(days))
                    }
                }
                .font(Font.allo(.footnote)).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text.shell(label))
            }
        }

        private func decision(_ point: SubscriptionDecisionPoint) -> some View {
            HStack(spacing: 8) {
                Capsule().fill(paint.tint).frame(width: paint.weight(lit: true))
                VStack(alignment: .leading, spacing: 4) {
                    Text.shell("Decide by \(text.day(point.decideBy))").font(Font.allo(.subheadline, weight: .medium))
                    text.sentence(point, accounts: accounts, today: scale.window.start).font(Font.allo(.subheadline))
                        .foregroundStyle(Lumen.secondaryInk)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.vertical, 4)
        }
    }

    private struct NativeSubscriptionLaneMarks: View {
        private static let gate: CGFloat = 7
        let lane: NativeSubscriptionLane
        let scale: NativeSubscriptionTimeScale
        @NativeSubscriptionPaint private var paint
        @Environment(\.layoutDirection) private var direction

        @ScaledMetric(relativeTo: .caption2) private var bellSize: CGFloat = 9

        private static let height: CGFloat = 28
        private static let level: CGFloat = 20

        private var large: Set<FinancialDate> {
            Set(
                lane.decisions.compactMap { point in
                    if case .largeRenewal(_, let day) = point.kind { day } else { nil }
                })
        }

        var body: some View {
            let paint = self.paint
            let large = large
            Canvas { context, size in
                let inset = NativeSubscriptionTimeScale.inset
                var thread = Path()
                thread.move(to: CGPoint(x: inset, y: Self.level))
                thread.addLine(to: CGPoint(x: size.width - inset, y: Self.level))
                context.stroke(thread, with: .color(paint.ink.opacity(paint.dim)), style: paint.style())
                for day in lane.charges {
                    let radius: CGFloat = large.contains(day) ? 5 : 3.5
                    let place = scale.position(day, width: size.width)
                    context.fill(
                        Path(
                            ellipseIn: CGRect(
                                x: place - radius, y: Self.level - radius, width: 2 * radius, height: 2 * radius)),
                        with: .color(paint.ink))
                }
                for point in lane.decisions {
                    let place = scale.position(point.decideBy, width: size.width)
                    var gate = Path()
                    gate.move(to: CGPoint(x: place, y: Self.level - Self.gate))
                    gate.addLine(to: CGPoint(x: place, y: Self.level + Self.gate))
                    context.stroke(gate, with: .color(paint.tint), style: paint.style(lit: true))
                }
                let bell = context.resolve(
                    Text(Image(systemName: "bell.fill")).font(.system(size: bellSize)).foregroundStyle(
                        Lumen.secondaryInk))
                for day in lane.reminders {
                    context.draw(bell, at: CGPoint(x: scale.position(day, width: size.width), y: 5))
                }
            }
            .frame(height: Self.height)
            .drawnFromLeading(direction)
            .background { NativeSubscriptionMonthRules(scale: scale) }
            .accessibilityHidden(true)
        }
    }
#endif
