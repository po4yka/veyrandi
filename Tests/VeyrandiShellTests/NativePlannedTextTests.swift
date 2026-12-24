#if os(iOS)
    import Foundation
    import Testing
    import VeyrandiApplication
    import VeyrandiCore

    @testable import VeyrandiUI

    struct NativePlannedTextTests {
        private let locale = Locale(identifier: "en_US")
        private let today: FinancialDate
        private let rule = EntityID<RepeatingPayment>()
        private let owner = EntityID<Subscription>()

        init() throws { today = try FinancialDate(year: 2026, month: 9, day: 24) }

        private func payment(status: NativeOccurrenceStatus = .planned) throws -> NativePlannedItem {
            .init(
                source: .payment(plan: rule, slot: today), name: "Rent 900", date: today,
                amount: try Money("900.50", currency: .eur), isEstimate: false, status: status, category: "Housing")
        }

        private func charge(on date: FinancialDate) throws -> NativePlannedItem {
            .init(
                source: .subscription(owner), name: "Netflix", date: date, amount: try Money("12.99", currency: .eur),
                isEstimate: false, status: nil)
        }

        @Test func hiddenRowsShowNoNameCategoryOrAmount() throws {
            let text = NativePlannedText(locale: locale, hidden: true)
            let rent = try payment()
            let netflix = try charge(on: today)
            #expect(text.name(rent) == "Repeating payment")
            #expect(text.name(netflix) == "Subscription")
            #expect(text.detail(rent, today: today) == nil)
            #expect(!text.amount(rent).contains("900"))
            for label in [text.accessibilityLabel(rent, today: today), text.accessibilityLabel(netflix, today: today)] {
                #expect(!label.contains("Rent"))
                #expect(!label.contains("Housing"))
                #expect(!label.contains("Netflix"))
                #expect(!label.contains("900"))
                #expect(!label.contains("12.99"))
                #expect(label.contains("Planned, not paid"))
            }
        }

        @Test func hiddenRowsKeepOneNumberPerSourceAndSpeakEachDate() throws {
            let other = EntityID<Subscription>()
            let numbers = NativePlanNumbers(subscriptions: [owner, other], payments: [rule])
            let reordered = NativePlanNumbers(subscriptions: [other, owner], payments: [rule])
            let text = NativePlannedText(locale: locale, hidden: true, numbers: numbers)
            let first = try charge(on: today)
            let next = try charge(on: today.adding(days: 7))
            let firstName = text.name(first)
            #expect(firstName == "Subscription 1" || firstName == "Subscription 2")
            #expect(firstName == text.name(next))
            #expect(firstName == reordered.subscription(owner, locale: locale))
            #expect(firstName != numbers.subscription(other, locale: locale))
            #expect(try text.name(payment()) == "Repeating payment 1")
            for item in [first, next, try payment()] {
                let label = text.accessibilityLabel(item, today: today)
                #expect(label.contains(text.date(item.date)))
                #expect(!label.contains("Netflix"))
                #expect(!label.contains("Rent"))
                #expect(!label.contains("€"))
            }
        }

        @Test func hiddenDayKeepsTheScheduleAndDropsTheTotal() throws {
            let text = NativePlannedText(locale: locale, hidden: true)
            let day = try NativePlannedDay(date: today, items: [try payment(), try charge(on: today)])
            #expect(text.total(day) == nil)
            let label = text.tileLabel(day, today: today)
            #expect(label.contains("2 planned items"))
            #expect(!label.contains("900"))
            #expect(!label.contains("€"))
            #expect(text.figure(day) == "2 planned items")
        }

        @Test func dateColumnUsesShortCapitalizedNames() throws {
            let day = try FinancialDate(year: 2026, month: 10, day: 1)
            let english = NativePlannedText(locale: Locale(identifier: "en_US"), hidden: false)
            let russian = NativePlannedText(locale: Locale(identifier: "ru_RU"), hidden: false)
            #expect(english.weekday(day) == "Thu")
            #expect(english.month(day) == "Oct")
            #expect(russian.weekday(day) == "Чт")
            #expect(russian.month(day).hasPrefix("Окт"))
        }

        @Test func onlyTheFirstDayOfALaterMonthShowsItsMonth() throws {
            let groups = try [(9, 26), (9, 30), (10, 1), (10, 6)].map {
                try NativePlannedDay(date: FinancialDate(year: 2026, month: $0.0, day: $0.1), items: [])
            }
            let today = try FinancialDate(year: 2026, month: 9, day: 24)
            #expect(groups.map { $0.startsMonth(in: groups, after: today) } == [false, false, true, false])
            let later = Array(groups.dropFirst(2))
            #expect(later.map { $0.startsMonth(in: later, after: today) } == [true, false])
        }

        @Test func visibleRowSaysItIsPlannedAndNotPaid() throws {
            let text = NativePlannedText(locale: locale, hidden: false)
            let rent = try payment()
            #expect(text.detail(rent, today: today) == "Housing")
            let label = text.accessibilityLabel(rent, today: today)
            #expect(label.hasPrefix("Rent 900, Housing, Planned, not paid, "))
            #expect(label.contains("900.50"))
        }

        @Test func incomeShowsAPlusAndStaysApartFromThePayments() throws {
            let text = NativePlannedText(locale: locale, hidden: false)
            let salary = NativePlannedItem(
                source: .payment(plan: rule, slot: today), name: "Salary", date: today,
                amount: try Money("2000", currency: .eur), isEstimate: false, status: .planned, isIncome: true)
            #expect(text.amount(salary) == "+€2,000.00")
            #expect(text.accessibilityLabel(salary, today: today).contains("Planned, not received"))
            let day = try NativePlannedDay(date: today, items: [try payment(), salary])
            #expect(text.total(day) == "€900.50 · +€2,000.00")
            #expect(NativePlannedText(locale: locale, hidden: true).total(day) == nil)
        }

        @Test func aChargeBeforeTodayIsHandledAndOneFromTodayRenews() throws {
            let text = NativePlannedText(locale: locale, hidden: false)
            let past = try charge(on: try today.adding(days: -1))
            #expect(text.detail(past, today: today) == "Handled")
            #expect(text.accessibilityLabel(past, today: today).contains("Handled"))
            #expect(!text.accessibilityLabel(past, today: today).contains("not paid"))
            #expect(text.detail(try charge(on: today), today: today) == "Renews")
        }

        @Test func anOverduePaymentNamesItsState() throws {
            let text = NativePlannedText(locale: locale, hidden: false)
            let overdue = try payment(status: .overdue)
            #expect(text.detail(overdue, today: today) == "Overdue")
            #expect(text.accessibilityLabel(overdue, today: today).contains("Overdue"))
            #expect(!text.accessibilityLabel(overdue, today: today).contains("not paid"))
        }

        @Test func aPaymentOpensItsOccurrenceAndAChargeItsSubscription() throws {
            let space = UUID()
            #expect(
                NativePlannedDestination(source: try payment().source, root: .planning, spaceID: space)
                    == .occurrence(.init(plan: rule, slot: today)))
            #expect(
                NativePlannedDestination(source: try charge(on: today).source, root: .planning, spaceID: space)
                    == .page(.subscription(root: .planning, spaceID: space, ownerID: owner.rawValue)))
            #expect(
                NativePlannedDestination(source: try charge(on: today).source, root: .transactions, spaceID: space)
                    == .page(.subscription(root: .transactions, spaceID: space, ownerID: owner.rawValue)))
        }

        @Test func reportsUseGregorianMonthsWithAnAlternateDisplayCalendar() throws {
            let locale = Locale(identifier: "en_US@calendar=islamic-umalqura")
            let day = try FinancialDate(year: 2026, month: 11, day: 22)
            let date = try #require(NativeFinancialDay.display(day))
            let period = try #require(OverviewPresentation.month(containing: date))
            #expect(period.start == (try FinancialDate(year: 2026, month: 11, day: 1)))
            #expect(period.end == (try FinancialDate(year: 2026, month: 11, day: 30)))
            #expect(OverviewPresentation.monthLabel(date, locale: locale) == "Nov 2026")
            let next = try #require(OverviewPresentation.adjacentMonth(to: date, step: 1))
            #expect(NativeFinancialDay.from(next) == (try FinancialDate(year: 2026, month: 12, day: 1)))
        }

        @Test func weekStartComesFromTheRegionAndOrdersTheHeader() {
            let monday = NativeCalendarWeekStart.firstWeekday(Locale(identifier: "ru_RU"))
            let sunday = NativeCalendarWeekStart.firstWeekday(Locale(identifier: "en_US"))
            #expect(monday == 2)
            #expect(sunday == 1)
            #expect(
                LumenWeekday.names(firstWeekday: 2, locale: locale, abbreviated: true) == [
                    "Mo", "Tu", "We", "Th", "Fr", "Sa", "Su",
                ])
            #expect(
                LumenWeekday.names(firstWeekday: 1, locale: Locale(identifier: "ru_RU"), abbreviated: true) == [
                    "Вс", "Пн", "Вт", "Ср", "Чт", "Пт", "Сб",
                ])
            #expect(
                LumenWeekday.spokenNames(firstWeekday: 2, locale: locale) == [
                    "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday",
                ])
            #expect(LumenWeekday.names(firstWeekday: 2, locale: locale).first == "M")
            #expect(LumenWeekday.names(firstWeekday: 1, locale: locale).first == "S")
            #expect(LumenWeekday.names(firstWeekday: 1, locale: locale).last == "S")
        }

        @Test func theStoredWeekStartOverridesTheRegionAndMovesNoDate() throws {
            let region = Locale(identifier: "en_US")
            let chosen = try NativeInterfacePreferences(weekStart: .monday).displayLocale(overriding: region)
            #expect(NativeCalendarWeekStart.firstWeekday(region) == 1)
            #expect(NativeCalendarWeekStart.firstWeekday(chosen) == 2)
            let week = try NativeCalendarWeek(
                containing: today, firstWeekday: NativeCalendarWeekStart.firstWeekday(chosen))
            #expect(NativeStoryMonth.weekday(of: try #require(week.days.first)) == 2)
            #expect(week.days.contains(today))
        }

        @Test func weekRangeNamesBothEndsInTheLanguageOfTheInterface() throws {
            let week = try NativeCalendarWeek(containing: today, firstWeekday: 2)
            let english = NativePlannedText(locale: locale, hidden: false).weekRange(week)
            #expect(english.contains("21") && english.contains("27") && english.contains("Sep"))
            let russian = NativePlannedText(locale: Locale(identifier: "ru_RU"), hidden: false).weekRange(week)
            #expect(russian.contains("21") && russian.contains("27") && russian.contains("сент"))
            #expect(!russian.contains(" к "))
        }

        @Test func tileSaysWhatTheDayHolds() throws {
            let text = NativePlannedText(locale: locale, hidden: false)
            let empty = try NativePlannedDay(date: try today.adding(days: 1), items: [])
            #expect(text.tileLabel(empty, today: today).hasSuffix("nothing planned"))
            let past = try NativePlannedDay(date: try today.adding(days: -1), items: [])
            #expect(text.tileLabel(past, today: today).hasSuffix("past day"))
            let current = try NativePlannedDay(date: today, items: [try charge(on: today)])
            #expect(text.tileLabel(current, today: today).contains("Today"))
            #expect(text.tileLabel(current, today: today).contains("1 planned item"))
        }
        @Test func analyticsUsesTheSameWeekStartAsTheCalendar() {
            let sunday = Locale(identifier: "en_US")
            let monday = Locale(identifier: "en_GB")
            #expect(NativeCalendarWeekStart.firstWeekday(sunday) == 1)
            #expect(NativeCalendarWeekStart.firstWeekday(monday) == 2)
            #expect(NativeAnalyticsSession.firstWeekday(referenceDate: nil, locale: sunday) == 7)
            #expect(NativeAnalyticsSession.firstWeekday(referenceDate: nil, locale: monday) == 1)
        }

        @MainActor @Test func aDenseSpokeRingUsesTheList() {
            #expect(NativeRadialPlanChart.targetsFit(4, width: 280))
            #expect(!NativeRadialPlanChart.targetsFit(12, width: 280))
            #expect(NativeRadialPlanChart.targetsFit(12, width: 372))
            #expect(!NativeRadialPlanChart.targetsFit(30, width: 372))
        }

        @Test("Each weekly column keeps a full touch target up to the iPad width limit")
        func dayWidths() {
            let minimum = LumenCalendarTileMetrics.minimumWidth
            #expect(minimum == 326)
            for width in [minimum, 330, 332, 350, 385, 386, 400, 800] {
                let gap = LumenCalendarTileMetrics.gap(width: width)
                let column = (min(width, LumenCalendarTileMetrics.maximumWidth) - 6 * gap) / 7
                #expect((44...64).contains(column))
            }
        }
    }
#endif
