import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacMonthPicker: View {
    let month: NativeStoryMonth
    @Binding var key: Int
    @Binding var day: FinancialDate?

    var body: some View {
        HStack(spacing: 8) {
            Button("Previous month", systemImage: "chevron.backward") { move(-1) }
                .disabled(month.previousIfAvailable == nil)
            if let date = month.displayDate(in: .current) {
                Button {
                    if let today = MacFinancialDateText.localDay(Date()) { key = today.year * 100 + today.month }
                    day = nil
                } label: {
                    Text(date, format: .dateTime.month(.wide).year())
                }.help("Current month")
            }
            Button("Next month", systemImage: "chevron.forward") { move(1) }
                .disabled(month.adjacentIfAvailable(step: 1) == nil)
        }
        .buttonStyle(.borderless).labelStyle(.iconOnly).fixedSize()
    }

    private func move(_ step: Int) {
        guard let value = month.adjacentIfAvailable(step: step) else { return }
        day = nil
        key = value.year * 100 + value.month
    }
}

struct MacDayLine: View {
    let month: NativeStoryMonth
    let results: NativeTransactionResults
    @Binding var selection: FinancialDate?
    @Environment(\.locale) private var locale
    @Environment(\.macPalette) private var palette
    @State private var currency: Currency?
    @State private var hover: FinancialDate?

    private struct Point: Identifiable {
        let day: FinancialDate
        let empty: Bool
        let totals: NativeTransactionTotals.Line?
        var id: FinancialDate { day }
        var magnitude: Double { abs(totals?.expense.amount.doubleApproximation ?? 0) }
    }

    private var currencies: [Currency] { results.totals.lines.map(\.expense.currency) }
    private var selectedCurrency: Currency? {
        currency.flatMap { currencies.contains($0) ? $0 : nil } ?? currencies.first
    }

    private var points: [Point] {
        guard let period = month.periodIfAvailable else { return [] }
        let days = Dictionary(uniqueKeysWithValues: results.days.map { ($0.date, $0) })
        let code = selectedCurrency
        return (1...period.end.day).compactMap { number in
            guard let day = FinancialDate.ifValid(year: month.year, month: month.month, day: number) else { return nil }
            let record = days[day]
            return Point(
                day: day, empty: record?.records.isEmpty ?? true,
                totals: record?.totals.lines.first { $0.expense.currency == code })
        }
    }

    var body: some View {
        let series = points
        let largest = series.map(\.magnitude).max() ?? 0
        VStack(spacing: 4) {
            HStack {
                Text("Daily expense").font(Font.allo(.subheadline))
                if currencies.count > 1 {
                    Picker("Currency", selection: Binding(get: { selectedCurrency }, set: { currency = $0 })) {
                        ForEach(currencies, id: \.self) { Text(verbatim: $0.code).tag(Optional($0)) }
                    }.labelsHidden().fixedSize()
                }
                Spacer()
                if let current = series.first(where: { $0.day == (hover ?? selection) }) {
                    MacFinancialDateText(day: current.day)
                    if let totals = current.totals {
                        LumenMoneyText(money: totals.expense, size: .row)
                    }
                }
                if selection != nil { Button("Show all days") { selection = nil } }
            }.frame(minHeight: 26)
            HStack(alignment: .bottom, spacing: 0) {
                ForEach(series) { point in
                    bar(point, largest: largest)
                }
            }
        }
        .padding(.horizontal, 12)
    }

    private var mark: Color { Color(ShellTint.markAssetName(for: palette), bundle: .presentation) }

    private func bar(_ point: Point, largest: Double) -> some View {
        let height = largest > 0 ? point.magnitude / largest * 46 : 0
        let selected = selection == point.day
        return Button {
            selection = selected ? nil : point.day
        } label: {
            VStack(spacing: 4) {
                Capsule()
                    .fill(point.totals?.expense.isNegative == true ? Lumen.income : mark)
                    .frame(maxWidth: 16).frame(height: max(2, height))
                    .opacity(point.empty ? 0.14 : selected || hover == point.day ? 1 : 0.66)
                    .frame(maxWidth: .infinity, minHeight: 46, alignment: .bottom)
                Text(point.day.day, format: .number).font(Font.allo(.footnote)).fixedSize().frame(width: 1)
                    .opacity(point.day.day == 1 || point.day.day.isMultiple(of: 5) || selected ? 1 : 0)
            }
            .background(selected ? Color.accentColor.opacity(0.12) : .clear, in: .capsule)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(point.empty)
        .onHover { inside in hover = inside ? point.day : nil }
        .accessibilityLabel(MacFinancialDateText.label(point.day, locale: locale, calendar: locale.calendar) ?? "")
        .accessibilityValue(point.totals.map { LumenFigureParts.spoken($0.expense, locale: locale) } ?? "")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
