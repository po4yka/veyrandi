#if DEBUG
    import Charts
    import SwiftUI
    import VeyrandiCore
    import VeyrandiPresentation

    struct PrototypeLead: View {
        let records: [PrototypeRecord]
        let hidden: Bool
        let stacked: Bool
        @Binding var selectedDay: Int?

        private var totals: [(currency: String, income: Decimal, expense: Decimal)] {
            Dictionary(grouping: records, by: \.currency)
                .map { key, value in
                    (
                        key, value.filter { $0.amount > 0 }.reduce(Decimal.zero) { $0 + $1.amount },
                        value.filter { $0.amount < 0 }.reduce(Decimal.zero) { $0 - $1.amount }
                    )
                }
                .sorted { $0.currency < $1.currency }
        }

        var body: some View {
            let layout =
                stacked
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 16))
                : AnyLayout(HStackLayout(alignment: .top, spacing: 28))
            layout {
                summary.fixedSize(horizontal: true, vertical: false)
                PrototypeDailyExpenseChart(records: records, hidden: hidden, selectedDay: $selectedDay)
            }
            .macCard()
        }

        @ViewBuilder private var summary: some View {
            VStack(alignment: .leading, spacing: 8) {
                Text(PrototypeWords.period(to: PrototypePeriod.today))
                    .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                if let main = totals.first {
                    Text(
                        PrototypeFigures.styled(
                            main.income - main.expense, main.currency, size: 34, weight: .bold, hidden: hidden)
                    )
                    .lineLimit(1)
                    ForEach(totals.dropFirst(), id: \.currency) { other in
                        Text(
                            PrototypeFigures.styled(
                                other.income - other.expense, other.currency, size: 15, hidden: hidden))
                    }
                    HStack(spacing: 20) {
                        part(PrototypeWords.income, main.income, main.currency, color: Lumen.income)
                        part(PrototypeWords.expense, main.expense, main.currency, color: .primary)
                    }
                    .padding(.top, 8)
                }
            }
        }

        private func part(_ label: String, _ amount: Decimal, _ currency: String, color: Color) -> some View {
            VStack(alignment: .leading, spacing: 0) {
                Text(label).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                Text(PrototypeFigures.plain(amount, currency, signed: false, hidden: hidden))
                    .font(Font.allo(.subheadline, weight: .medium)).monospacedDigit()
                    .foregroundStyle(hidden ? Color.primary : color)
            }
        }
    }

    struct PrototypeDailyExpenseChart: View {
        let records: [PrototypeRecord]
        let hidden: Bool
        @Binding var selectedDay: Int?
        @State private var hoveredDay: Int?

        private var spent: [Int: Double] {
            Dictionary(grouping: records.filter { $0.currency == PrototypeLook.bookCurrency && $0.amount < 0 }) {
                PrototypePeriod.day($0.day)
            }
            .mapValues { $0.reduce(0.0) { $0 - $1.amount.doubleApproximation } }
        }

        private var incomeDays: Set<Int> {
            Set(records.filter { $0.kind == .income }.map { PrototypePeriod.day($0.day) })
        }

        private var ceiling: Double { max(50, ((spent.values.max() ?? 0) / 50).rounded(.up) * 50) }

        private var average: Double { spent.values.reduce(0, +) / Double(PrototypePeriod.today) }

        private var readout: String {
            guard !hidden else { return "" }
            if let day = hoveredDay ?? selectedDay, day <= PrototypePeriod.today {
                return dayLabel(day)
            }
            return PrototypeWords.aDay(euro(average))
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(PrototypeWords.dailyExpense)
                    Spacer()
                    if selectedDay != nil, hoveredDay == nil || hoveredDay == selectedDay, !hidden {
                        filter
                    } else {
                        Text(readout).monospacedDigit().contentTransition(.identity).padding(.vertical, 4)
                    }
                }
                .font(Font.allo(.footnote))
                .foregroundStyle(Lumen.secondaryInk)
                chart.frame(height: 100).padding(.top, 4)
            }
            .frame(minWidth: 240, maxWidth: .infinity)
        }

        private var filter: some View {
            Button {
                selectedDay = nil
            } label: {
                HStack(spacing: 4) {
                    Text(readout).monospacedDigit()
                    Image(systemName: "xmark.circle.fill")
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(PrototypeLook.tint.opacity(0.14), in: .capsule)
                .foregroundStyle(PrototypeLook.tint)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(PrototypeWords.showAllDays)
            .help(PrototypeWords.showAllDays)
        }

        private var chart: some View {
            let spent = spent
            return Chart {
                ForEach(1...PrototypePeriod.length, id: \.self) { day in
                    if day <= PrototypePeriod.today {
                        BarMark(x: dayValue(day), y: amountValue(hidden ? 40 : spent[day] ?? 0), width: .fixed(7))
                            .cornerRadius(Lumen.barRadius)
                            .foregroundStyle(style(day))
                    } else {
                        PointMark(x: dayValue(day), y: amountValue(0))
                            .symbolSize(14)
                            .foregroundStyle(Color.primary.opacity(0.18))
                    }
                    if incomeDays.contains(day), !hidden {
                        PointMark(x: dayValue(day), y: amountValue(0))
                            .symbolSize(22)
                            .foregroundStyle(Lumen.income)
                            .offset(y: 9)
                    }
                }
                if !hidden {
                    RuleMark(y: .value(PrototypeWords.average, average))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
                        .foregroundStyle(Lumen.secondaryInk.opacity(0.7))
                }
            }
            .chartXScale(domain: 0.5...(Double(PrototypePeriod.length) + 0.5))
            .chartYScale(domain: 0...ceiling)
            .chartXAxis { dayAxis }
            .chartYAxis { amountAxis }
            .chartOverlay { proxy in
                GeometryReader { geometry in
                    if let plot = proxy.plotFrame.map({ geometry[$0] }) {
                        dayButtons.frame(width: plot.width, height: geometry.size.height).offset(x: plot.minX)
                    }
                }
            }
            .accessibilityLabel(PrototypeWords.dailyExpense)
        }

        private var dayAxis: some AxisContent {
            AxisMarks(values: [1, 7, 14, 21, 28]) { value in
                AxisValueLabel(anchor: .top) {
                    if let day = value.as(Int.self) {
                        Text(verbatim: "\(day)")
                            .font(Font.allo(.footnote, weight: day == PrototypePeriod.today ? .medium : .regular))
                            .foregroundStyle(day == PrototypePeriod.today ? PrototypeLook.tint : Lumen.secondaryInk)
                            .padding(.top, 8)
                    }
                }
            }
        }

        private var amountAxis: some AxisContent {
            AxisMarks(position: .trailing, values: [0, ceiling / 2, ceiling]) { value in
                AxisGridLine().foregroundStyle(Color.primary.opacity(0.08))
                if !hidden, let amount = value.as(Double.self) {
                    AxisValueLabel {
                        Text(
                            Decimal(amount).formatted(
                                .currency(code: PrototypeLook.bookCurrency).precision(.fractionLength(0))
                                    .locale(PrototypeLook.locale))
                        )
                        .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                    }
                }
            }
        }

        private func dayValue(_ day: Int) -> PlottableValue<Int> { .value(PrototypeWords.day, day) }

        private func amountValue(_ amount: Double) -> PlottableValue<Double> { .value(PrototypeWords.expense, amount) }

        private func euro(_ amount: Double) -> String {
            PrototypeFigures.plain(Decimal(amount), PrototypeLook.bookCurrency, signed: false, hidden: false)
        }

        private var dayButtons: some View {
            HStack(spacing: 0) {
                ForEach(1...PrototypePeriod.length, id: \.self) { day in
                    Button {
                        selectedDay = selectedDay == day ? nil : day
                    } label: {
                        Rectangle().fill(.clear).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(day > PrototypePeriod.today)
                    .onHover { inside in
                        if inside { hoveredDay = day } else if hoveredDay == day { hoveredDay = nil }
                    }
                    .accessibilityLabel(dayLabel(day))
                    .accessibilityAddTraits(day == selectedDay ? .isSelected : [])
                }
            }
        }

        private func dayLabel(_ day: Int) -> String {
            let date = PrototypePeriod.date(day)
                .formatted(.dateTime.month(.abbreviated).day().locale(PrototypeLook.locale))
            return hidden ? date : "\(date) · \(euro(spent[day] ?? 0))"
        }

        private func style(_ day: Int) -> AnyShapeStyle {
            if day == selectedDay || (selectedDay == nil && day == PrototypePeriod.today) {
                return AnyShapeStyle(PrototypeLook.tint)
            }
            let dimmed = selectedDay != nil || (hoveredDay != nil && hoveredDay != day)
            return AnyShapeStyle(Color.primary.opacity(dimmed ? 0.35 : 0.7))
        }
    }
#endif
