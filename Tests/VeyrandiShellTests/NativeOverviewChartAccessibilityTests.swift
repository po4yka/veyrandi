#if os(iOS)
    import Accessibility
    import Foundation
    import Testing
    import VeyrandiCore

    @testable import VeyrandiApplication
    @testable import VeyrandiUI

    @Suite("Native daily-chart accessibility")
    struct NativeOverviewChartAccessibilityTests {
        @Test("Empty-record days retain real zero values, full dates and a nondegenerate Audio Graph axis")
        func zeroDays() throws {
            let days = try (1...3).map { try day($0, spending: "0") }
            let descriptor = model(days).makeChartDescriptor()
            let dates = try #require(descriptor.xAxis as? AXCategoricalDataAxisDescriptor)
            #expect(dates.categoryOrder == ["September 1, 2026", "September 2, 2026", "September 3, 2026"])
            #expect(descriptor.series.map(\.name) == ["Expense", "Income"])
            #expect(descriptor.series.allSatisfy { !$0.isContinuous && $0.dataPoints.count == 3 })
            #expect(descriptor.series.flatMap(\.dataPoints).allSatisfy { $0.yValue?.__number == 0 })
            #expect(descriptor.series[0].dataPoints[0].label == "September 1, 2026, Expense, 0.00 euros")
            #expect(descriptor.yAxis?.range == 0...1)
            #expect(descriptor.yAxis?.valueDescriptionProvider(0) == "0.00 euros")
            #expect(descriptor.summary?.contains("EUR") == true)
            #expect(days.allSatisfy { $0.eventIDs.isEmpty })
        }

        @Test("Audio Graph retains uncapped expense, refunds and income with exact labels")
        func completeValues() throws {
            let days = try [
                day(1, spending: "752.50", income: "3410"), day(2, spending: "-12.34"),
                day(3, spending: "0.01"),
            ]
            let descriptor = model(days).makeChartDescriptor()
            #expect(descriptor.series[0].dataPoints.map { $0.yValue?.__number } == [752.5, -12.34, 0.01])
            #expect(descriptor.series[1].dataPoints.map { $0.yValue?.__number } == [3410, 0, 0])
            #expect(descriptor.series[0].dataPoints[0].label == "September 1, 2026, Expense, 752.50 euros")
            #expect(descriptor.series[0].dataPoints[1].label == "September 2, 2026, Expense, −12.34 euros")
            #expect(descriptor.series[1].dataPoints[0].label == "September 1, 2026, Income, 3,410.00 euros")
            #expect(descriptor.yAxis?.range == -12.34...3410)
            #expect(descriptor.yAxis?.valueDescriptionProvider(750) == "EUR")
        }

        @Test("Unavailable days retain their dates and never become zero; future days have no data points")
        func unavailableAndFuture() throws {
            let days = try [
                day(1, spending: "0"), day(2, spending: "123", complete: false),
                day(3, spending: "42", currency: .usd), day(4, spending: "0", canSelect: false),
            ]
            let descriptor = model(days).makeChartDescriptor()
            let dates = try #require(descriptor.xAxis as? AXCategoricalDataAxisDescriptor)
            #expect(dates.categoryOrder.count == 4)
            for series in descriptor.series {
                #expect(series.dataPoints.count == 3)
                #expect(series.dataPoints[0].yValue != nil)
                #expect(series.dataPoints[1].yValue == nil)
                #expect(series.dataPoints[2].yValue == nil)
                #expect(series.dataPoints[1].label?.contains("September 2, 2026") == true)
                #expect(series.dataPoints[1].label?.hasSuffix("Unavailable") == true)
                #expect(series.dataPoints[2].label?.hasSuffix("Unavailable") == true)
            }
            #expect(descriptor.summary?.contains("Unavailable values") == true)
            #expect(descriptor.summary?.contains("September 2, 2026") == true)
            #expect(descriptor.summary?.contains("September 3, 2026") == true)
            #expect(descriptor.series.flatMap(\.dataPoints).allSatisfy { $0.label?.contains("123") == false })
        }

        @Test("Full Russian dates, exact currency and estimates remain localized", arguments: [Currency.eur, .usd])
        func localizedValues(currency: Currency) throws {
            let days = try [day(1, spending: "12.34", currency: currency, estimated: true)]
            let descriptor = model(days, currency: currency, locale: russianLocale).makeChartDescriptor()
            let money = try Money("12.34", currency: currency)
            let expected = OverviewPresentation.spoken(money, estimated: true, locale: russianLocale)
            #expect(descriptor.title == "Расходы по дням")
            #expect(descriptor.series[0].dataPoints[0].label == "1 сентября 2026 г., Расход, " + expected)
            #expect(descriptor.yAxis?.valueDescriptionProvider(12.34) == expected)
            #expect(descriptor.yAxis?.title.contains(currency.code) == true)
        }

        @Test("A converted expense leaves income exact in the same day")
        func exactIncome() throws {
            let days = try [day(1, spending: "7.12", income: "45", estimated: true)]
            let descriptor = model(days).makeChartDescriptor()
            let expense = OverviewPresentation.spoken(
                try Money("7.12", currency: .eur), estimated: true, locale: englishLocale)
            #expect(descriptor.series[0].dataPoints[0].label == "September 1, 2026, Expense, " + expense)
            #expect(descriptor.series[1].dataPoints[0].label == "September 1, 2026, Income, 45.00 euros")
        }

        @Test("A converted income leaves the expense exact in the same day")
        func exactExpense() throws {
            let exact = try day(1, spending: "7.12", income: "45")
            let converted = NativeOverviewDay(
                date: exact.date, income: exact.income, expense: exact.expense, netSpending: exact.netSpending,
                eventIDs: [], canSelect: true, complete: true, expenseEstimated: false, incomeEstimated: true,
                holdsImported: false, life: exact.life)
            let descriptor = model([converted]).makeChartDescriptor()
            let income = OverviewPresentation.spoken(
                try Money("45", currency: .eur), estimated: true, locale: englishLocale)
            #expect(descriptor.series[0].dataPoints[0].label == "September 1, 2026, Expense, 7.12 euros")
            #expect(descriptor.series[1].dataPoints[0].label == "September 1, 2026, Income, " + income)
        }

        @Test("Different exact sums sharing one Double coordinate keep both original labels")
        func collidingGeometry() throws {
            let days = try [day(1, spending: "9007199254740992"), day(2, spending: "9007199254740993")]
            let descriptor = model(days).makeChartDescriptor()
            let points = descriptor.series[0].dataPoints
            let coordinate = try #require(points[0].yValue?.__number)
            #expect(points[1].yValue?.__number == coordinate)
            #expect(points[0].label?.hasSuffix("9,007,199,254,740,992.00 euros") == true)
            #expect(points[1].label?.hasSuffix("9,007,199,254,740,993.00 euros") == true)
            let spoken = descriptor.yAxis?.valueDescriptionProvider(coordinate)
            #expect(spoken?.contains("9,007,199,254,740,992.00 euros") == true)
            #expect(spoken?.contains("9,007,199,254,740,993.00 euros") == true)
        }

        @Test("Updating an existing descriptor replaces old financial data and removes it when hidden")
        func updatesAndPrivacy() throws {
            let original = model(try [day(1, spending: "752.50")]).makeChartDescriptor()
            let replacement = model(try [day(2, spending: "12")])
            replacement.updateChartDescriptor(original)
            #expect(original.series[0].dataPoints.count == 1)
            #expect(original.series[0].dataPoints[0].label == "September 2, 2026, Expense, 12.00 euros")
            #expect(original.yAxis?.valueDescriptionProvider(752.5) == "EUR")
            let hidden = model(try [day(1, spending: "752.50")], hidden: true)
            hidden.updateChartDescriptor(original)
            #expect(original.series.isEmpty)
            #expect(original.yAxis == nil)
            #expect((original.xAxis as? AXCategoricalDataAxisDescriptor)?.categoryOrder.isEmpty == true)
            #expect(original.summary == "Amounts are hidden")
            #expect(hidden.summary == "Amounts are hidden")
            replacement.updateChartDescriptor(original)
            #expect(original.series[0].dataPoints[0].label == "September 2, 2026, Expense, 12.00 euros")
            #expect(original.yAxis?.valueDescriptionProvider(12) == "12.00 euros")
        }

        @Test("Values of imported days end with the imported-history note in English and Russian")
        func importedHistory() throws {
            let days = try [day(1, spending: "40"), day(2, spending: "12")]
            let imported: Set = [days[0].date]
            let english = model(days, imported: imported).makeChartDescriptor()
            #expect(
                english.series[0].dataPoints[0].label == "September 1, 2026, Expense, 40.00 euros, imported history")
            #expect(english.series[0].dataPoints[1].label == "September 2, 2026, Expense, 12.00 euros")
            let russian = model(days, locale: russianLocale, imported: imported).makeChartDescriptor()
            #expect(russian.series[0].dataPoints[0].label?.hasSuffix(", импортированная история") == true)
            #expect(model(days, hidden: true, imported: imported).makeChartDescriptor().series.isEmpty)
        }

        @Test("Only the analytics chart marks imported days, never in hidden mode; a run spans empty days")
        func importedRuns() throws {
            let days = try [
                day(1, spending: "40", imported: true), day(2, spending: "0"), day(3, spending: "12", imported: true),
                day(4, spending: "9", imported: false), day(5, spending: "30", imported: true),
                day(6, spending: "0", canSelect: false, imported: true),
            ]
            let analytics = NativeImportedHistoryMarks(days: days, marks: true, hidden: false)
            #expect(analytics.days == Set([days[0], days[2], days[4]].map(\.date)))
            #expect(analytics.runs == [[days[0].date, days[2].date], [days[4].date]])
            #expect(analytics.labelled == [days[0].date, days[2].date])
            let overview = NativeImportedHistoryMarks(days: days, marks: false, hidden: false)
            #expect(overview.days.isEmpty && overview.runs.isEmpty)
            let hidden = NativeImportedHistoryMarks(days: days, marks: true, hidden: true)
            #expect(hidden.days.isEmpty && hidden.runs.isEmpty)
        }

        @Test("A caption of a time figure names no currency code")
        func timeCaption() throws {
            let range = try FinancialDateRange(
                start: FinancialDate(year: 2026, month: 9, day: 1), end: FinancialDate(year: 2026, month: 9, day: 24))
            let time = OverviewPresentation.scope(range, currency: .eur, time: true, locale: englishLocale)
            let money = OverviewPresentation.scope(range, currency: .eur, time: false, locale: englishLocale)
            #expect(!time.contains("EUR"))
            #expect(money == time + " · EUR")
        }

        private func model(
            _ days: [NativeOverviewDay], currency: Currency = .eur, locale: Locale = englishLocale,
            hidden: Bool = false,
            imported: Set<FinancialDate> = []
        ) -> NativeOverviewChartAccessibility {
            .init(
                days: days, currency: currency, locale: locale, hidden: hidden, imported: imported, time: nil,
                figures: FigureRenderer(selected: false, lifeTime: nil, hidden: hidden, locale: locale))
        }

        private func day(
            _ number: Int, spending: String, income: String = "0", currency: Currency = .eur,
            complete: Bool = true, canSelect: Bool = true, estimated: Bool = false, imported: Bool? = nil
        ) throws -> NativeOverviewDay {
            let expense = try ExactQuantity(value: ExactRational(ExactDecimal(spending)), unit: .money(currency))
            let received = try ExactQuantity(value: ExactRational(ExactDecimal(income)), unit: .money(currency))
            return try .init(
                date: FinancialDate(year: 2026, month: 9, day: number), income: received, expense: expense,
                netSpending: expense, eventIDs: imported == nil ? [] : [.init()], canSelect: canSelect,
                complete: complete, expenseEstimated: estimated, incomeEstimated: false,
                holdsImported: imported == true,
                life: NativeLifeTimeReportParts(rows: [], refunds: NativeLifeTimeRefunds(events: [])))
        }
    }
#endif
