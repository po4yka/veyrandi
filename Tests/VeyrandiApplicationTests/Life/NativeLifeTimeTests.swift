import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeLifeTimeTests {
    private let day: FinancialDate
    private let instant = Date(timeIntervalSince1970: 1_780_000_000)

    init() throws {
        day = try FinancialDate(year: 2026, month: 3, day: 10)
    }

    private func eur(_ value: String) throws -> Money { try Money(value, currency: .eur) }

    private func job(_ rate: String, archived: Bool = false) throws -> NativeJob {
        let definition = try PayDefinition(basis: .hourly(eur(rate)), adjustments: PayAdjustments())
        let start = try FinancialDate(year: 2026, month: 1, day: 1)
        return NativeJob(
            name: "Cafe", currency: .eur, terms: [NativeJobTerms(starts: start, definition: definition)],
            archived: archived, createdAt: instant)
    }

    private func value(_ amount: String, rate: String = "20") throws -> NativeLifeTimeValue {
        let time = try #require(
            NativeLifeTime(settings: .init(payPerHour: eur(rate)), jobs: [], rates: nil))
        return try #require(time.value(of: eur(amount), on: day))
    }

    @Test func aValueBelowOneHourShowsWholeMinutes() throws {
        let value = try value("15")
        #expect(value.unit == .minutes)
        #expect(try value.number == ExactDecimal("45"))
    }

    @Test func zeroKeepsTheWorkDaysOfItsPageAndASmallValueKeepsItsMinutes() throws {
        let none = try value("0").inWorkDays
        #expect(none.unit == .days && none.number == .zero)
        let small = try value("1").inWorkDays
        #expect(try small.unit == .minutes && small.number == ExactDecimal("3"))
        #expect(try value("120").inWorkDays.unit == .days)
    }

    @Test func aValueBelowTwoDaysShowsHours() throws {
        let six = try value("120")
        #expect(six.unit == .hours)
        #expect(try six.number == ExactDecimal("6"))
        let thirty = try value("600")
        #expect(thirty.unit == .hours)
        #expect(try thirty.number == ExactDecimal("30"))
        #expect(thirty.isMoreThanOneDay)
        #expect(try value("480").isMoreThanOneDay)
        #expect(try !value("160").isMoreThanOneDay)
        #expect(try value("161").isMoreThanOneDay)
        #expect(!six.isMoreThanOneDay)
    }

    @Test func aValueFromTwoDaysShowsWorkDaysOfEightHours() throws {
        let month = try value("4800")
        #expect(month.unit == .days)
        #expect(try month.number == ExactDecimal("30"))
        #expect(try value("1200").number == ExactDecimal("7.5"))
        #expect(try value("3410").number == ExactDecimal("21.3"))
        #expect(try value("960").number == ExactDecimal("6"))
        #expect(try value("960").unit == .days)
        #expect(try value("958").unit == .hours)
    }

    @Test func theUnitFollowsTheRoundedValue() throws {
        #expect(try value("19.98").unit == .hours)
        #expect(try value("19.98").number == ExactDecimal("1"))
        #expect(try value("959.4").unit == .days)
        #expect(try value("959.4").number == ExactDecimal("6"))
        #expect(try value("0").unit == .hours)
    }

    @Test func aNegativeBalanceKeepsItsSign() throws {
        let debt = try value("-480")
        #expect(debt.unit == .hours)
        #expect(try debt.number == ExactDecimal("-24"))
        #expect(try value("-9600").number == ExactDecimal("-60"))
    }

    @Test func aSelectedJobHasPriorityOverAnEnteredRate() throws {
        let job = try job("10")
        let settings = NativePurchaseSettings(payPerHour: try eur("20"), payJob: job.id)
        let time = try #require(NativeLifeTime(settings: settings, jobs: [job], rates: nil))
        #expect(try time.value(of: eur("120"), on: day)?.number == ExactDecimal("12"))
    }

    @Test func anArchivedOrMissingJobFallsBackToTheEnteredRate() throws {
        let archived = try job("10", archived: true)
        let settings = NativePurchaseSettings(payPerHour: try eur("20"), payJob: archived.id)
        for jobs in [[archived], []] {
            let time = try #require(NativeLifeTime(settings: settings, jobs: jobs, rates: nil))
            #expect(try time.value(of: eur("120"), on: day)?.number == ExactDecimal("6"))
        }
    }

    @Test func noBasisGivesNoLifeTime() throws {
        #expect(NativeLifeTime(settings: .init(), jobs: [], rates: nil) == nil)
        let missing = NativePurchaseSettings(payJob: try job("10").id)
        #expect(NativeLifeTime(settings: missing, jobs: [], rates: nil) == nil)
    }

    @Test func aRecordInAnotherCurrencyWithoutAQuoteHasNoValueAndNoTotal() throws {
        let time = try #require(NativeLifeTime(settings: .init(payPerHour: eur("20")), jobs: [], rates: nil))
        let foreign = try Money("100", currency: .usd)
        #expect(time.value(of: foreign, on: day) == nil)
        #expect(time.total([(try eur("120"), day), (foreign, day)]) == nil)
        #expect(try time.total([(eur("120"), day), (eur("-120"), day)])?.number == ExactDecimal("0"))
        #expect(try time.total([(eur("4000"), day), (eur("800"), day)])?.number == ExactDecimal("30"))
    }

    private func raisedJob() throws -> NativeJob {
        let low = try PayDefinition(basis: .hourly(eur("10")), adjustments: PayAdjustments())
        let high = try PayDefinition(basis: .hourly(eur("20")), adjustments: PayAdjustments())
        return NativeJob(
            name: "Cafe", currency: .eur,
            terms: [
                NativeJobTerms(starts: try FinancialDate(year: 2026, month: 1, day: 1), definition: low),
                NativeJobTerms(starts: try FinancialDate(year: 2026, month: 2, day: 1), definition: high),
            ], createdAt: instant)
    }

    private func part(
        _ kind: NativeLifeTimePart.Kind, _ amount: String, month: Int,
        category: EntityID<VeyrandiCore.Category>? = nil
    ) throws -> NativeLifeTimePart {
        .init(
            kind: kind, amount: ExactRational(try ExactDecimal(amount)), currency: .eur,
            date: try FinancialDate(year: 2026, month: month, day: 15), category: category)
    }

    @Test func aPeriodSumsEachRecordAtThePayOfItsDate() throws {
        let job = try raisedJob()
        let time = try #require(NativeLifeTime(settings: .init(payJob: job.id), jobs: [job], rates: nil))
        let flow = time.flow([try part(.expense, "120", month: 1), try part(.expense, "120", month: 2)])
        #expect(try flow.expense == ExactRational(ExactDecimal("18")))
    }

    @Test func aSplitForeignRefundUsesEachPurchaseAndItsUncoveredRemainder() throws {
        let fixture = try NativePurchaseFixture()
        let january = try fixture.day(1, 15)
        let february = try fixture.day(2, 15)
        let march = try fixture.day(3, 15)
        let (book, events) = try fixture.book([
            .init(amount: "40", day: january, category: fixture.shopping),
            .init(amount: "60", day: february, category: fixture.eatingOut, currency: .usd),
        ])
        let expense = try #require(book.events.first { $0.id == events[0] })
        let command = try NativePurchaseRefund.prepare(
            of: expense, amount: eur("100"), on: march, read: fixture.entry.read(book),
            stamp: (fixture.entry.device, fixture.entry.instant),
            allocations: [
                try .init(purchase: events[0], received: eur("40"), coveredAmount: eur("40"), on: march),
                try .init(
                    purchase: events[1], received: eur("50"), coveredAmount: Money("60", currency: .usd), on: march),
            ])
        let updated = try book.applying(command, at: fixture.entry.instant).book
        let refund = try #require(updated.events.flatMap(\.components).first { $0.purpose == .refund })
        let refunds = NativeLifeTimeRefunds(events: updated.events)
        let job = try raisedJob()
        let time = try #require(
            NativeLifeTime(
                settings: .init(payJob: job.id), jobs: [job],
                rates: [try fixture.rate(.eur, .usd, "1.5", on: february)]))
        let result = try time.refundValue(component: refund, on: march, refunds: refunds).get()
        #expect(try result.hours == ExactRational(ExactDecimal("6.5")))
        let figure = NativeFigure(.refund(refund, march, refunds), as: .change)
        #expect(figure.time(in: time) == result)
        let withoutRates = try #require(NativeLifeTime(settings: .init(payJob: job.id), jobs: [job], rates: nil))
        #expect(figure.time(in: withoutRates) == nil)
        let half = try refunds.parts(component: refund.id, original: eur("50"), date: march)
        #expect(try time.flow(half).expense == ExactRational(ExactDecimal("-3.25")))
        let shopping = try refunds.parts(
            component: refund.id, original: eur("40"), date: march, category: fixture.shopping.id)
        let food = try refunds.parts(
            component: refund.id, original: eur("50"), date: march, category: fixture.eatingOut.id)
        let unassigned = try refunds.parts(component: refund.id, original: eur("10"), date: march, category: nil)
        #expect(try time.flow(shopping).expense == ExactRational(ExactDecimal("-4")))
        #expect(try time.flow(food).expense == ExactRational(ExactDecimal("-2")))
        #expect(try time.flow(unassigned).expense == ExactRational(ExactDecimal("-0.5")))
        let lateQuote = try #require(
            NativeLifeTime(
                settings: .init(payJob: job.id), jobs: [job], rates: [fixture.rate(.eur, .usd, "1.5", on: march)]))
        let refundEvent = try #require(updated.events.first { $0.components.contains(refund) })
        let detail = try NativeLifeTimeRecord(event: refundEvent, time: lateQuote, refunds: refunds)
        let line = try #require(detail.lines.first)
        #expect(line.time == .failure(.missingQuote(.init(source: .eur, destination: .usd), date: february)))
        #expect(detail.cost == nil)
    }

    @Test func differentRatesCanChangeTheLargestCategory() throws {
        let job = try raisedJob()
        let time = try #require(NativeLifeTime(settings: .init(payJob: job.id), jobs: [job], rates: nil))
        let housing = EntityID<VeyrandiCore.Category>()
        let food = EntityID<VeyrandiCore.Category>()
        let flow = time.flow([
            try part(.income, "200", month: 2), try part(.expense, "80", month: 2, category: housing),
            try part(.expense, "60", month: 1, category: food),
        ])
        #expect(try flow.income == ExactRational(ExactDecimal("10")))
        #expect(try flow.expense == ExactRational(ExactDecimal("10")))
        #expect(flow.difference == .zero)
        #expect(flow.largest == [food])
        #expect(try flow.categories[housing] == ExactRational(ExactDecimal("4")))
    }

    @Test func aMissingEquivalentLeavesNoTotalOnThatSide() throws {
        let time = try #require(NativeLifeTime(settings: .init(payPerHour: eur("20")), jobs: [], rates: nil))
        let foreign = NativeLifeTimePart(
            kind: .expense, amount: ExactRational(try ExactDecimal("50")), currency: .usd, date: day)
        let flow = time.flow([try part(.income, "200", month: 3), foreign])
        #expect(flow.expense == nil)
        #expect(flow.difference == nil)
        #expect(flow.largest.isEmpty)
        #expect(try flow.income == ExactRational(ExactDecimal("10")))
    }

    @Test func housingAtTwentyAndFoodAtFiveNameFoodAsTheLargestInTime() throws {
        let slow = try PayDefinition(basis: .hourly(eur("5")), adjustments: PayAdjustments())
        let fast = try PayDefinition(basis: .hourly(eur("20")), adjustments: PayAdjustments())
        let job = NativeJob(
            name: "Cafe", currency: .eur,
            terms: [
                NativeJobTerms(starts: try FinancialDate(year: 2026, month: 1, day: 1), definition: slow),
                NativeJobTerms(starts: try FinancialDate(year: 2026, month: 2, day: 1), definition: fast),
            ], createdAt: instant)
        let time = try #require(NativeLifeTime(settings: .init(payJob: job.id), jobs: [job], rates: nil))
        let housing = EntityID<VeyrandiCore.Category>()
        let food = EntityID<VeyrandiCore.Category>()
        let amounts = [housing: "80", food: "40"]
        let flow = time.flow([
            try part(.expense, "80", month: 2, category: housing), try part(.expense, "40", month: 1, category: food),
        ])
        #expect(amounts.max { Int($0.value) ?? 0 < Int($1.value) ?? 0 }?.key == housing)
        #expect(try flow.expense == ExactRational(ExactDecimal("12")))
        #expect(flow.largest == [food])
        #expect(try flow.categories[food] == ExactRational(ExactDecimal("8")))
        #expect(try flow.categories[housing] == ExactRational(ExactDecimal("4")))
    }

    @Test func incomeAndInterestGiveEquivalentsAndABalanceGivesDays() throws {
        let time = try #require(NativeLifeTime(settings: .init(payPerHour: eur("20")), jobs: [], rates: nil))
        let income = try #require(time.value(of: eur("2400"), on: day))
        #expect(income.unit == .days)
        #expect(try income.number == ExactDecimal("15"))
        #expect(try time.value(of: eur("240"), on: day)?.number == ExactDecimal("12"))
        let mixed = time.flow([try part(.income, "240", month: 3), try part(.income, "240", month: 3)])
        #expect(try mixed.income == ExactRational(ExactDecimal("24")))
        let balance = try #require(time.value(of: eur("9600"), on: day))
        #expect(balance.unit == .days)
        #expect(try balance.number == ExactDecimal("60"))
        let cost = try #require(time.value(of: eur("600"), on: day))
        #expect(cost.unit == .hours)
        #expect(try cost.number == ExactDecimal("30"))
        #expect(cost.isMoreThanOneDay)
    }
}

extension NativeLifeTimeTests {
    @Test func aConverterRoundsOnlyWhenItReturnsMoneyInTheEarningCurrency() throws {
        let time = try #require(NativeLifeTime(settings: .init(payPerHour: eur("25")), jobs: [], rates: nil))
        let rate = try #require(time.rate(on: day))
        let displayed = try #require(rate.shownTime(for: eur("10")))
        #expect(displayed.unit == .minutes)
        #expect(try displayed.number == ExactDecimal("24"))
        #expect(try rate.shownMoney(forMinutes: displayed.number) == eur("10"))
        #expect(try rate.shownMoney(forMinutes: ExactDecimal("1.5")) == eur("0.62"))
        #expect(try rate.shownMoney(forMinutes: ExactDecimal("4.5")) == eur("1.88"))
    }

    @Test func anUnlinkedRefundUsesItsOwnDateEvenWhenTheJobHasNoEarlierTerms() throws {
        let fixture = try NativePurchaseFixture()
        let job = try job("20")
        let time = try #require(NativeLifeTime(settings: .init(payJob: job.id), jobs: [job], rates: nil))
        let first = try fixture.event(
            .init(amount: "60", day: FinancialDate(year: 2025, month: 12, day: 31), purpose: .refund))
        let second = try fixture.event(.init(amount: "60", day: day, purpose: .refund))
        let refunds = NativeLifeTimeRefunds(events: [first, second])
        let before = try NativeLifeTimeRecord(event: first, time: time, refunds: refunds)
        let after = try NativeLifeTimeRecord(event: second, time: time, refunds: refunds)
        #expect(before.lines.first?.time == .failure(.noTerms))
        let line = try #require(after.lines.first)
        #expect(try line.time.get().hours == ExactRational(ExactDecimal("3")))
        #expect(after.cost == nil)
        #expect(!line.expense && !line.income)
    }

    @Test func reclassifiedRefundSplitsCanCrossPurchaseRates() throws {
        let fixture = try NativePurchaseFixture()
        let january = try fixture.day(1, 15)
        let february = try fixture.day(2, 15)
        let march = try fixture.day(3, 15)
        let (book, ids) = try fixture.book([
            .init(amount: "40", day: january, category: fixture.shopping),
            .init(amount: "60", day: february, category: fixture.eatingOut),
        ])
        let first = try #require(book.events.first { $0.id == ids[0] })
        let command = try NativePurchaseRefund.prepare(
            of: first, amount: eur("100"),
            parts: [
                .init(amount: eur("70"), category: .init(spaceID: fixture.space, id: fixture.shopping.id)),
                .init(amount: eur("30"), category: .init(spaceID: fixture.space, id: fixture.eatingOut.id)),
            ],
            on: march, read: fixture.entry.read(book), stamp: (fixture.entry.device, fixture.entry.instant),
            allocations: [
                try .init(purchase: ids[0], received: eur("40"), coveredAmount: eur("40"), on: march),
                try .init(purchase: ids[1], received: eur("60"), coveredAmount: eur("60"), on: march),
            ])
        let updated = try book.applying(command, at: fixture.entry.instant).book
        let refund = try #require(updated.events.flatMap(\.components).first { $0.purpose == .refund })
        let index = NativeLifeTimeRefunds(events: updated.events)
        let shopping = try index.parts(
            component: refund.id, original: eur("70"), date: march, category: fixture.shopping.id)
        let food = try index.parts(
            component: refund.id, original: eur("30"), date: march, category: fixture.eatingOut.id)
        let indexed = NativeLifeTimeRefunds(ledger: updated)
        let indexedShopping = try indexed.parts(
            component: refund.id, original: eur("70"), date: march, category: fixture.shopping.id)
        let indexedFood = try indexed.parts(
            component: refund.id, original: eur("30"), date: march, category: fixture.eatingOut.id)
        #expect(indexedShopping == shopping)
        #expect(indexedFood == food)
        let job = try raisedJob()
        let time = try #require(NativeLifeTime(settings: .init(payJob: job.id), jobs: [job], rates: nil))
        #expect(try time.flow(shopping).expense == ExactRational(ExactDecimal("-5.5")))
        #expect(try time.flow(food).expense == ExactRational(ExactDecimal("-1.5")))
        #expect(try time.flow(shopping + food).expense == ExactRational(ExactDecimal("-7")))
    }
}
