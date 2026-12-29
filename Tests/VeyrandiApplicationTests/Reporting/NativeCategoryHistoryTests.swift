import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeCategoryHistoryTests {
    private struct Book {
        let base: NativeBudgetEnvelopeFixture
        let dollars: AccountUnit
        var payees: [String: Counterparty] = [:]
        var events: [LedgerEvent] = []
        var plans: [BudgetPlan] = []
        var opened: FinancialDate

        init(opened month: Int, _ day: Int = 1, year: Int = 2026) throws {
            base = try .init()
            dollars = try AccountUnit(
                metadata: base.metadata, account: .init(spaceID: base.space, id: base.account.id), currency: .usd)
            opened = try .init(year: year, month: month, day: day)
        }

        mutating func add(
            _ amount: String, _ month: Int, _ day: Int, payee: String? = nil, refund: Bool = false,
            currency: Currency = .eur, category: VeyrandiCore.Category?? = nil, year: Int = 2026
        ) throws {
            let money = try Money(amount, currency: currency)
            let payee = try payee.map { name in
                let known = try payees[name] ?? Counterparty(metadata: base.metadata, name: name)
                payees[name] = known
                return ScopedReference<Counterparty>(spaceID: base.space, id: known.id)
            }
            let component = try EventComponent(
                metadata: base.metadata, purpose: refund ? .refund : .expense, amount: money, counterparty: payee)
            let reference = ScopedReference<EventComponent>(spaceID: base.space, id: component.id)
            let split = try (category ?? base.groceries).map {
                try ClassificationSplit(
                    metadata: base.metadata, component: reference, amount: money,
                    category: .init(spaceID: base.space, id: $0.id))
            }
            let movement = try AccountMovement(
                metadata: base.metadata, component: reference, unit: currency == .eur ? base.unit : dollars,
                amount: refund ? money : money.negated())
            events.append(
                try LedgerEvent(
                    metadata: base.metadata,
                    dates: .init(
                        financialDate: .init(year: year, month: month, day: day), recordedAt: base.instant),
                    content: .init(
                        components: [component], movements: [movement], classifications: [split].compactMap(\.self))))
        }

        func input(
            _ range: NativeAnalyticsRange = .month, containing day: FinancialDate? = nil,
            filter: NativeAnalyticsFilter = .init()
        ) throws -> NativeAnalyticsInput {
            let openings = try [
                AccountOpening(metadata: base.metadata, unit: base.unit, amount: base.eur("9000"), date: opened),
                AccountOpening(
                    metadata: base.metadata, unit: dollars, amount: Money("9000", currency: .usd), date: opened),
            ]
            let book = try LedgerBook(
                spaceID: base.space, accounts: [base.account], units: [base.unit, dollars], openings: openings,
                events: events, catalog: .init(categories: base.categories, counterparties: Array(payees.values)),
                planning: .init(budgets: plans))
            return try .init(
                read: .init(
                    ledger: book,
                    basis: .init(
                        spaceID: base.space, principal: base.principal, storeID: base.storeID,
                        storeGeneration: book.generation,
                        accessRevision: .init(spaceID: base.space, generation: .initial))),
                scope: .init(range: range, containing: day ?? base.today, firstWeekday: 1), today: base.today,
                reportingCurrency: .eur, filter: filter)
        }

        func history(_ input: NativeAnalyticsInput) throws -> NativeCategoryHistory {
            try NativeCategoryProjection.calculate(input, category: base.groceries.id)
        }

        func history() throws -> NativeCategoryHistory { try history(input()) }
    }

    private func amounts(_ values: [ExactQuantity]) throws -> [String] {
        try values.map { try NativeMoneyDisplay.displayAmount($0).money.amount.canonicalString }
    }

    @Test func usualLevelIsTheMedianOfTheSameDaysOfAtLeastThreeMonths() throws {
        var book = try Book(opened: 6)
        try book.add("100", 6, 10)
        try book.add("30", 7, 10)
        try book.add("50", 8, 10)
        try book.add("500", 8, 28)
        try book.add("60", 9, 5)
        try book.add("20", 9, 20)
        let history = try book.history()
        let baseline = try #require(history.baseline)
        #expect(baseline.kind == .usual(periods: 3))
        #expect(try amounts([baseline.amount, baseline.change]) == ["50", "30"])
        #expect(try amounts(history.earlier.map(\.amount)) == ["50", "30", "100"])
        #expect(history.earlier.first?.compared == (try .init(start: book.base.day(8, 1), end: book.base.day(8, 24))))
        #expect(history.levels.count == 24)
        #expect(baseline.levels.count == 30)
        #expect(try amounts([baseline.levels[8], baseline.levels[23], baseline.levels[29]]) == ["0", "50", "100"])
        #expect(try amounts([history.levels[3], history.levels[4], history.levels[23]]) == ["0", "60", "80"])
    }

    @Test func theTimeUnitComparesTheWorkTimeOfTheSameDays() throws {
        let pay = try Money("10", currency: .eur)
        let time = try #require(NativeLifeTime(settings: .init(payPerHour: pay), jobs: [], rates: nil))
        var book = try Book(opened: 7)
        try book.add("30", 7, 10)
        try book.add("50", 8, 10)
        try book.add("500", 8, 28)
        try book.add("80", 9, 5)
        #expect(try book.history().baselineHours(in: time) == ExactRational(ExactDecimal("5")))
        book.opened = try book.base.day(6, 1)
        try book.add("100", 6, 10)
        let usual = try book.history()
        #expect(usual.baseline?.kind == .usual(periods: 3))
        #expect(try usual.baselineHours(in: time) == ExactRational(ExactDecimal("5")))
    }

    @Test func medianOfAnEvenNumberOfMonthsIsTheMiddleOfTheTwoMiddleTotals() throws {
        var book = try Book(opened: 5)
        for (month, amount) in [(5, "10"), (6, "20"), (7, "31"), (8, "90"), (9, "40")] {
            try book.add(amount, month, 3)
        }
        let baseline = try #require(try book.history().baseline)
        #expect(baseline.kind == .usual(periods: 4))
        #expect(try amounts([baseline.amount, baseline.change]) == ["25.5", "14.5"])
    }

    @Test func fewerThanThreeMonthsCompareWithTheSameDaysOfThePreviousMonth() throws {
        var book = try Book(opened: 7)
        try book.add("10", 7, 2)
        try book.add("90", 8, 24)
        try book.add("70", 8, 25)
        try book.add("60", 9, 24)
        let baseline = try #require(try book.history().baseline)
        #expect(baseline.kind == .previous(try .init(start: book.base.day(8, 1), end: book.base.day(8, 24))))
        #expect(try amounts([baseline.amount, baseline.change]) == ["90", "-30"])
        #expect(try amounts([baseline.levels[29]]) == ["160"])
    }

    @Test func monthBeforeTheFirstRecordOfTheBookOrOfTheCategoryIsNotAZero() throws {
        var partial = try Book(opened: 8, 10)
        try partial.add("10", 8, 12)
        try partial.add("60", 9, 5)
        #expect(try partial.history().baseline == nil)

        var later = try Book(opened: 3)
        try later.add("45", 3, 5, category: later.base.transport)
        try later.add("10", 8, 12)
        try later.add("60", 9, 5)
        let history = try later.history()
        #expect(history.earlier.count == 1)
        #expect(try amounts([#require(history.baseline).amount]) == ["10"])
    }

    @Test func refundLowersTheTotalAndTheHistoryAgreesWithTheReport() throws {
        var book = try Book(opened: 9)
        try book.add("100", 9, 5)
        try book.add("40", 9, 8, refund: true)
        try book.add("7", 9, 8)
        let input = try book.input()
        let history = try book.history(input)
        let row = try #require(try NativeAnalyticsProjection.calculate(input).categories.first)
        #expect(history.levels.last == row.amount)
        #expect(try amounts(history.steps.compactMap(\.amount)) == ["100", "-33"])
        #expect(Set(history.steps.flatMap(\.events)) == Set(row.eventIDs))
    }

    @Test func missingRateGivesNoLevelsAndLeavesTheMonthOutOfTheComparison() throws {
        var earlier = try Book(opened: 8)
        try earlier.add("10", 8, 5, currency: .usd)
        try earlier.add("60", 9, 5)
        let compared = try earlier.history()
        #expect(compared.earlier.isEmpty)
        #expect(compared.baseline == nil)
        #expect(compared.levels.count == 24)

        var current = try Book(opened: 8)
        try current.add("10", 8, 5)
        try current.add("60", 9, 5, payee: "Market")
        try current.add("5", 9, 6, payee: "Bakery", currency: .usd)
        let incomplete = try current.history()
        #expect(incomplete.levels.isEmpty)
        #expect(incomplete.baseline == nil)
        #expect(incomplete.parts.isEmpty)
        #expect(incomplete.steps.map { $0.amount == nil } == [false, true])
    }

    @Test func partsAreThePayeesByAmountAndTheRestAndTheyAddUp() throws {
        var book = try Book(opened: 9)
        try book.add("20", 9, 2, payee: "Bakery")
        try book.add("50", 9, 3, payee: "Market")
        try book.add("15", 9, 4, payee: "Bakery")
        #expect(try book.history().parts.map(\.kind) == [.named("Market"), .named("Bakery")])
        try book.add("9", 9, 5)
        let history = try book.history()
        #expect(history.parts.map(\.kind) == [.named("Market"), .named("Bakery"), .other])
        #expect(try amounts(history.parts.map(\.amount)) == ["50", "35", "9"])
        #expect(history.parts.map(\.events.count) == [1, 2, 1])
    }

    @Test func sevenPayeesShowTheFiveLargestAndOneRest() throws {
        var book = try Book(opened: 9)
        for index in 1...7 { try book.add("\(index)", 9, index, payee: "Shop \(index)") }
        let parts = try book.history().parts
        #expect(parts.count == 6)
        #expect(parts.last?.kind == .other)
        #expect(try amounts([#require(parts.last).amount]) == ["3"])
    }

    @Test func onePayeeSplitsTheCategoryOnlyBesideOtherRecords() throws {
        var book = try Book(opened: 9)
        try book.add("20", 9, 2, payee: "Market")
        #expect(try book.history().parts.isEmpty)
        try book.add("9", 9, 5)
        #expect(try book.history().parts.map(\.kind) == [.named("Market"), .other])
    }

    @Test func yearCollectsRecordsByMonthAndComparesTheSameDays() throws {
        var book = try Book(opened: 1)
        try book.add("10", 1, 5)
        try book.add("5", 1, 20)
        try book.add("7", 9, 3)
        let history = try book.history(book.input(.year))
        #expect(history.levels.count == 267)
        #expect(try amounts(history.steps.compactMap(\.amount)) == ["15", "7"])
        #expect(history.steps.last?.period == (try .init(start: book.base.day(9, 1), end: book.base.day(9, 24))))
        #expect(history.baseline == nil)
    }

    @Test func aLeapYearComparesTheSameDates() throws {
        var book = try Book(opened: 1, year: 2023)
        for year in 2023...2026 { try book.add("4", 9, 24, year: year) }
        try book.add("9", 9, 25, year: 2024)
        let history = try book.history(book.input(.year))
        #expect(try amounts(history.earlier.map(\.amount)) == ["4", "4", "4"])
        #expect(history.baseline?.kind == .usual(periods: 3))
        #expect(history.baseline?.change.value.isZero == true)
    }

    @Test func customPeriodThatEndsAfterTodayStopsAtToday() throws {
        var book = try Book(opened: 6)
        try book.add("30", 9, 5)
        var filter = NativeAnalyticsFilter()
        filter.period = try .init(start: book.base.day(9, 1), end: book.base.day(9, 30))
        let history = try book.history(book.input(filter: filter))
        #expect(history.period == filter.period)
        #expect(history.covered.end == book.base.today)
        #expect(history.levels.count == 24)
    }

    @Test func customPeriodHasNoEarlierPeriods() throws {
        var book = try Book(opened: 6)
        try book.add("10", 7, 5)
        try book.add("30", 9, 5)
        var filter = NativeAnalyticsFilter()
        filter.period = try .init(start: book.base.day(9, 1), end: book.base.day(9, 10))
        let history = try book.history(book.input(filter: filter))
        #expect(history.period == filter.period)
        #expect(history.levels.count == 10)
        #expect(history.earlier.isEmpty)
        #expect(history.baseline == nil)
    }

    @Test func recordsWithNoCategoryHaveTheirOwnHistory() throws {
        var book = try Book(opened: 9)
        try book.add("30", 9, 5)
        try book.add("4", 9, 6, category: .some(nil))
        let history = try NativeCategoryProjection.calculate(book.input(), category: nil)
        #expect(try amounts(history.steps.compactMap(\.amount)) == ["4"])
    }

    @Test func envelopeBelongsToTheCurrentPeriodOfAnUnfilteredReport() throws {
        var book = try Book(opened: 8)
        book.plans = [try book.base.plan()]
        try book.add("243.10", 9, 5)
        let envelope = try #require(try book.history().envelope)
        #expect(envelope.budgetID == book.base.budget.id)
        #expect(envelope.figures.remaining == (try book.base.eur("6.90")))
        #expect(envelope.lastDay == (try book.base.day(9, 30)))
        #expect(try book.history(book.input(containing: book.base.day(8, 10))).envelope == nil)
        var filter = NativeAnalyticsFilter()
        filter.account = book.base.account.id
        #expect(try book.history(book.input(filter: filter)).envelope == nil)
        #expect(try NativeCategoryProjection.calculate(book.input(), category: book.base.coffee.id).envelope == nil)
    }

    @Test func paymentOfARepeatingPlanIsApartFromTheOthers() throws {
        let fixture = try NativeEntryFixture()
        let metadata = fixture.source.metadata
        let housing = try VeyrandiCore.Category(metadata: metadata, name: "Housing", color: .housing)
        let account = ScopedReference<AccountUnit>(spaceID: fixture.space, id: fixture.sourceUnit.id)
        let category = ScopedReference<VeyrandiCore.Category>(spaceID: fixture.space, id: housing.id)
        let first = try FinancialDate(year: 2026, month: 10, day: 1)
        let stamp = { (minute: Double) in
            NativeOccurrenceStamp(
                operationID: UUID(), deviceID: fixture.device, instant: fixture.instant.addingTimeInterval(minute * 60))
        }
        var book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        book = try book.applying(fixture.command("housing", [.category(housing)]), at: fixture.instant).book
        let rent = try NativeRepeatingPaymentInput(
            spaceID: fixture.space, name: "Rent", amount: Money("40", currency: .eur), isEstimate: false,
            account: account, category: category, note: nil, schedule: .monthly(every: 1, day: 1),
            missingDay: .lastValidDay, start: first, timeZoneIdentifier: "UTC")
        book = try book.applying(
            NativeOccurrenceCommands.save(rent, read: fixture.read(book), stamp: stamp(1)).command,
            at: stamp(1).instant
        ).book
        let due = try #require(
            try NativeOccurrenceAgenda.occurrence(plan: rent.id, slot: first, in: book, asOf: first))
        book = try book.applying(
            NativeOccurrenceCommands.approve(due, read: fixture.read(book), stamp: stamp(2)).command,
            at: stamp(2).instant
        ).book
        var draft = NativeEntryDraft(spaceID: fixture.space, date: first, kind: .expense)
        draft.source = account
        draft.category = category
        let single = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: Money("8", currency: .eur)), read: fixture.read(book),
            deviceID: fixture.device, instant: stamp(3).instant)
        book = try book.applying(single.command, at: stamp(3).instant).book
        let history = try NativeCategoryProjection.calculate(
            .init(
                read: fixture.read(book), scope: .init(range: .month, containing: first, firstWeekday: 1),
                today: first, reportingCurrency: .eur),
            category: housing.id)
        #expect(history.parts.map(\.kind) == [.repeating, .single])
        #expect(try amounts(history.parts.map(\.amount)) == ["40", "8"])
    }
}
