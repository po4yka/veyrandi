#if os(iOS)
    import Accessibility
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeOverviewChartAccessibility: AXChartDescriptorRepresentable {
        let title: String
        let summary: String
        private let dates: [String]
        private let rows: [Row]
        private let unit: String
        private let expenseTitle: String
        private let incomeTitle: String
        private let dateTitle: String
        private let locale: Locale

        init(
            days: [NativeOverviewDay], currency: Currency, locale: Locale, hidden: Bool,
            imported: Set<FinancialDate>, time: NativeOverviewDailyTime?, figures: FigureRenderer
        ) {
            let localizer = Localizer(locale: locale)
            self.locale = locale
            title = localizer("Daily expense")
            expenseTitle = localizer("Spent")
            incomeTitle = localizer("Income")
            dateTitle = localizer("Date")
            unit = time.map { $0.axis.unitName(locale: locale) } ?? currency.code
            guard !hidden else {
                dates = []; rows = []; summary = localizer("Amounts are hidden")
                return
            }
            let formatter = DateFormatter()
            formatter.locale = locale
            formatter.calendar = Calendar(identifier: .gregorian)
            formatter.timeZone = .gmt
            formatter.setLocalizedDateFormatFromTemplate("yMMMMd")
            dates = days.map { Self.date($0.date, formatter: formatter) }
            let context = Context(currency: currency, axis: time?.axis, figures: figures)
            let note = ", " + localizer("imported history")
            rows = zip(days, dates).compactMap { day, date in
                guard day.canSelect else { return nil }
                return Row(
                    date: date, note: imported.contains(day.date) ? note : "",
                    expense: Self.reading(day.netSpending, as: .level, day: day, in: context),
                    income: Self.reading(day.income, as: .income, day: day, in: context))
            }
            let period = [dates.first, dates.last].compactMap { $0 }.joined(separator: " – ")
            let unavailable = rows.filter { $0.expense.missing || $0.income.missing }.map(\.date)
            summary =
                ([period, unit]
                + (unavailable.isEmpty
                    ? [] : [localizer.labeled(localizer("Unavailable values"), unavailable.joined(separator: "; "))]))
                .filter { !$0.isEmpty }.joined(separator: ". ").withSinglePeriods
        }

        var days: [(id: String, label: String, value: String)] {
            rows.map { row in
                let value = [row.expense.spoken, incomeTitle, row.income.spoken].listed(in: locale)
                return (row.date, row.date + row.note, value)
            }
        }

        func makeChartDescriptor() -> AXChartDescriptor {
            let xAxis = AXCategoricalDataAxisDescriptor(title: dateTitle, categoryOrder: dates)
            let dataSeries: [AXDataSeriesDescriptor] =
                rows.isEmpty
                ? []
                : [
                    series(name: expenseTitle, reading: \.expense), series(name: incomeTitle, reading: \.income),
                ]
            return AXChartDescriptor(
                title: title, summary: summary, xAxis: xAxis, yAxis: rows.isEmpty ? nil : amountAxis(),
                additionalAxes: [], series: dataSeries)
        }

        func updateChartDescriptor(_ descriptor: AXChartDescriptor) {
            let updated = makeChartDescriptor()
            descriptor.title = updated.title
            descriptor.summary = updated.summary
            descriptor.xAxis = updated.xAxis
            descriptor.yAxis = updated.yAxis
            descriptor.additionalAxes = updated.additionalAxes
            descriptor.series = updated.series
        }

        private struct Context {
            let currency: Currency
            let axis: NativeChartTimeAxis?
            let figures: FigureRenderer
        }

        private struct Reading {
            let value: Double?
            let spoken: String
            var missing = false
        }

        private struct Row {
            let date: String
            let note: String
            let expense: Reading
            let income: Reading
        }

        private func series(name: String, reading: KeyPath<Row, Reading>) -> AXDataSeriesDescriptor {
            AXDataSeriesDescriptor(
                name: name, isContinuous: false,
                dataPoints: rows.map { row in
                    let value = row[keyPath: reading]
                    return AXDataPoint(
                        x: row.date, y: value.value, label: row.date + ", " + name + ", " + value.spoken + row.note)
                })
        }

        private func amountAxis() -> AXNumericDataAxisDescriptor {
            let readings = rows.flatMap { [$0.expense, $0.income] }
            let values = readings.compactMap(\.value)
            let lower = min(0, values.min() ?? 0)
            let upper = max(0, values.max() ?? 0)
            return AXNumericDataAxisDescriptor(
                title: expenseTitle + " / " + incomeTitle + (unit.isEmpty ? "" : " · " + unit),
                range: lower...(upper > lower ? upper : 1), gridlinePositions: []
            ) { value in
                let matches = readings.filter { $0.value == value }.map(\.spoken)
                return matches.isEmpty ? unit : Array(Set(matches)).sorted().joined(separator: "; ")
            }
        }

        private static func reading(
            _ quantity: ExactQuantity, as meaning: NativeFigure.Meaning, day: NativeOverviewDay,
            in context: Context
        ) -> Reading {
            let figures = context.figures
            let locale = figures.locale
            guard day.complete, let money = OverviewPresentation.money(quantity), money.currency == context.currency,
                let value = OverviewChartGeometry.value(quantity)
            else { return .init(value: nil, spoken: Localizer(locale: locale)("Unavailable"), missing: true) }
            if let axis = context.axis {
                let time = day.time(figures)
                let income = meaning == .income
                guard let time, let hours = OverviewChartGeometry.number(income ? time.hours.income : time.hours.spent)
                else {
                    return .init(
                        value: nil,
                        spoken: OverviewPresentation.spoken(
                            money, estimated: meaning == .income ? day.incomeEstimated : day.expenseEstimated,
                            locale: locale))
                }
                return .init(value: axis.plotted(hours), spoken: (income ? time.income : time.spent).spoken)
            }
            return .init(
                value: value,
                spoken: OverviewPresentation.spoken(
                    money, estimated: meaning == .income ? day.incomeEstimated : day.expenseEstimated, locale: locale))
        }

        private static func date(_ day: FinancialDate, formatter: DateFormatter) -> String {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = .gmt
            guard let date = calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day)) else {
                return Localizer(locale: formatter.locale)("Unavailable")
            }
            return formatter.string(from: date)
        }
    }
#endif
