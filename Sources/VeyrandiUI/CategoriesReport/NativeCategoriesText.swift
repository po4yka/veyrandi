#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    enum NativeCategoriesText {
        static func comparison(
            _ figure: NativeCategoriesFigure, locale: Locale
        ) -> (shown: String, spoken: String)? {
            guard let earlier = figure.standing.earlier else { return nil }
            let period = short(earlier.period, beside: figure.standing.current.period, locale: locale)
            guard let change = figure.standing.change else {
                let text = NativeOverviewMonthText.incomplete(
                    period, missing: figure.standing.missingRates, locale: locale)
                return (text, text)
            }
            guard let money = OverviewPresentation.money(change) else { return nil }
            let magnitude = money.isNegative ? money.negated() : money
            let estimated = figure.standing.changeEstimated
            let sentence = { (amount: String, period: String) in
                NativeOverviewMonthText.sentence(
                    period, amount: amount, isLess: figure.change?.hours.isNegative ?? money.isNegative,
                    isZero: figure.change?.isZero ?? money.amount.isZero, locale: locale)
            }
            return (
                sentence(
                    figure.changeSize?.shown
                        ?? NativeAnalyticsText.amount(magnitude, estimated: estimated, locale: locale),
                    SummaryChip.capsuleName(period)),
                sentence(
                    figure.changeSize?.spoken
                        ?? OverviewPresentation.spoken(magnitude, estimated: estimated, locale: locale), period)
            )
        }

        static func change(_ figure: NativeCategoriesFigure, locale: Locale) -> (shown: String, spoken: String)? {
            if let time = figure.change { return time.text }
            let estimated = figure.standing.changeEstimated
            return figure.changeMoney.map {
                (
                    NativeAnalyticsText.amount($0, estimated: estimated, signed: true, locale: locale),
                    OverviewPresentation.spoken($0, estimated: estimated, locale: locale, signed: true)
                )
            }
        }

        static func largest(
            _ sheet: NativeCategoriesSheet, of rows: [NativeOverviewCategory], locale: Locale
        ) -> (shown: String, spoken: String)? {
            guard let index = sheet.largest, rows.indices.contains(index),
                let change = change(sheet.rows[index], locale: locale)
            else { return nil }
            let name = rows[index].displayName(locale)
            return (
                NativeOverviewMonthText.largest(name, amount: change.shown, locale: locale),
                NativeOverviewMonthText.largest(name, amount: change.spoken, locale: locale)
            )
        }

        static func summary(_ figure: NativeCategoriesFigure, locale: Locale) -> String {
            let total =
                figure.time?.spoken
                ?? figure.money.map {
                    OverviewPresentation.spoken($0, estimated: figure.standing.current.isEstimated, locale: locale)
                } ?? Localizer(locale: locale)("Unavailable")
            return [
                OverviewPresentation.period(figure.standing.current.period, locale: locale), total,
                comparison(figure, locale: locale)?.spoken,
            ].compactMap(\.self).joined(separator: ", ")
        }

        static func short(
            _ period: FinancialDateRange, beside other: FinancialDateRange, locale: Locale
        ) -> String {
            guard period.start.year == other.end.year, let first = NativeFinancialDay.display(period.start),
                let last = NativeFinancialDay.display(period.end)
            else { return OverviewPresentation.period(period, locale: locale) }
            return (first..<last).formatted(
                Date.IntervalFormatStyle(locale: locale, calendar: locale.withFinancialMonths.calendar)
                    .day().month(.abbreviated))
        }
    }

    struct NativeCategoriesDescriptor: AXChartDescriptorRepresentable {
        private static let samples = 60
        let model: NativeCategoriesModel
        let locale: Locale

        func makeChartDescriptor() -> AXChartDescriptor {
            let localizer = Localizer(locale: locale)
            let title = localizer("Cumulative spending")
            let step = (model.lastDay - model.firstDay) / Self.samples + 1
            let days = (model.firstDay...model.lastDay).filter {
                ($0 - model.firstDay) % step == 0 || $0 == model.lastDay
            }
            let totals = model.totals(through: days)
            let points = zip(days, totals).compactMap { day, figure -> (day: Double, value: Double, spoken: String)? in
                guard let exact = figure.time?.hours ?? figure.standing.current.amount?.value,
                    let value = OverviewChartGeometry.number(exact)
                else { return nil }
                return (Double(day), value, NativeCategoriesText.summary(figure, locale: locale))
            }
            let values = points.map(\.value)
            let nearest = { (place: (Double, Double) -> Double) in
                points.min { place($0.day, $0.value) < place($1.day, $1.value) }?.spoken ?? ""
            }
            return AXChartDescriptor(
                title: title, summary: points.last?.spoken,
                xAxis: AXNumericDataAxisDescriptor(
                    title: localizer("Date"),
                    range: Double(model.firstDay)...Double(max(model.firstDay + 1, model.lastDay)),
                    gridlinePositions: []
                ) { number in nearest { day, _ in abs(day - number) } },
                yAxis: AXNumericDataAxisDescriptor(
                    title: localizer("Value"), range: min(0, values.min() ?? 0)...max(1, values.max() ?? 0),
                    gridlinePositions: []
                ) { number in nearest { _, value in abs(value - number) } },
                series: [
                    AXDataSeriesDescriptor(
                        name: title, isContinuous: true,
                        dataPoints: points.map { AXDataPoint(x: $0.day, y: $0.value, label: $0.spoken) })
                ])
        }
    }
#endif
