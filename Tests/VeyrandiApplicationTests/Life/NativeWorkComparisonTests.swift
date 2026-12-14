import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

extension NativeLifeRecordsTests {
    private func comparison(
        _ cost: NativeWorkCost?, _ earnings: NativeWorkEarnings, jobs: [NativeJob] = [], plans: [NativePlan] = [],
        book: LedgerBook? = nil, period: FinancialDateRange? = nil
    ) throws -> Result<NativeWorkResolved, NativeWorkGap> {
        let ledger = try book ?? fixture.book([]).0
        let dates = try period ?? FinancialDateRange(start: fixture.day(9, 1), end: fixture.day(9, 15))
        return try NativeWorkComparison.resolve(
            .init(cost: cost, earnings: earnings, period: dates), jobs: jobs, plans: plans, book: ledger,
            read: read(ledger))
    }

    private func hours(_ outcome: Result<NativeWorkResolved, NativeWorkGap>) throws -> ExactRational? {
        let resolved = try outcome.get()
        let ledger = try fixture.book([]).0
        return try resolved.calculate(read: read(ledger), cutoff: fixture.day(9, 30))?.workHours
    }

    private func price(_ amount: String) throws -> NativeWorkCost {
        .price(name: "Synthetic laptop", amount: try fixture.money(amount))
    }

    private func cafe() throws -> NativeJob {
        var job = NativeJob(
            name: "Cafe", currency: .eur, terms: [try hourly(from: fixture.day(9, 1))], createdAt: instant)
        job.shifts = [
            .init(details: try shift(10, from: 8, to: 16)), .init(details: try shift(11, from: 8, to: 16)),
            .init(details: try shift(25, from: 8, to: 16)),
        ]
        return job
    }

    @Test("Entered net pay and paid hours give the work hours of a price")
    func workComparisonEnteredEarnings() throws {
        let entered = NativeWorkEarnings.entered(netPay: try fixture.money("1000"), paidHours: try ExactDecimal("160"))
        #expect(try hours(comparison(price("100"), entered)) == ExactRational(ExactDecimal(integer: 16)))
    }

    @Test("Observed shifts in the dates give net or gross pay and the paid hours")
    func workComparisonShifts() throws {
        let job = try cafe()
        let net = try comparison(price("36"), .jobs([job.id], pay: .net, hours: .shifts), jobs: [job]).get()
        #expect(net.bases.map(\.earnings) == [try fixture.money("144.00")])
        #expect(net.paidHours == ExactRational(ExactDecimal(integer: 16)))
        #expect(try hours(.success(net)) == ExactRational(ExactDecimal(integer: 4)))
        let gross = try comparison(price("36"), .jobs([job.id], pay: .gross, hours: .shifts), jobs: [job])
        #expect(try gross.get().bases.map(\.earnings) == [try fixture.money("160.00")])
        #expect(try hours(gross) == ExactRational(ExactDecimal("3.6")))
    }

    private func salary(_ pay: String, per reference: String, from start: FinancialDate) throws -> NativeJob {
        NativeJob(
            name: "Studio", currency: .eur,
            terms: [
                .init(
                    starts: start,
                    definition: try .init(
                        basis: .fixed(try fixture.money(pay)),
                        adjustments: try .init(overtimeMultiplier: ExactDecimal("1"), userDeductionRate: .zero)),
                    referenceHours: try ExactDecimal(reference))
            ], createdAt: instant)
    }

    @Test("Pay terms give a rate an hour, with no pay share, and jobs combine at their average rate")
    func workComparisonTerms() throws {
        let start = try fixture.day(9, 1)
        let hourly = NativeJob(name: "Cafe", currency: .eur, terms: [try hourly(from: start)], createdAt: instant)
        let net = try comparison(price("36"), .jobs([hourly.id], pay: .net, hours: .terms), jobs: [hourly]).get()
        let result = try #require(try net.calculate(read: read(fixture.book([]).0), cutoff: fixture.day(9, 30)))
        #expect(result.workHours == ExactRational(ExactDecimal(integer: 4)))
        #expect(result.incomePeriods == nil)
        #expect(net.paidHours == nil)
        let monthly = try salary("3200", per: "160", from: start)
        let weekly = try salary("800", per: "40", from: start)
        for fixed in [monthly, weekly] {
            let both = try comparison(
                price("300"), .jobs([hourly.id, fixed.id], pay: .gross, hours: .terms), jobs: [hourly, fixed])
            #expect(try hours(both) == ExactRational(ExactDecimal(integer: 20)))
        }
        let fractional = NativeJob(
            name: "Shop", currency: .eur, terms: [try self.hourly("12.50", deduction: "0.2", from: start)],
            createdAt: instant)
        let exact = try comparison(price("25"), .jobs([fractional.id], pay: .net, hours: .terms), jobs: [fractional])
        #expect(try hours(exact) == ExactRational(ExactDecimal("2.5")))
    }

    @Test("A rate in another currency converts at the selected exchange rate, and a missing one gives no hours")
    func workComparisonTermsInAnotherCurrency() throws {
        let start = try fixture.day(9, 1)
        let terms = try NativeJobTerms(
            starts: start,
            definition: .init(
                basis: .hourly(Money("20", currency: .usd)),
                adjustments: .init(overtimeMultiplier: ExactDecimal("1"), userDeductionRate: .zero)))
        let job = NativeJob(name: "Remote", currency: .usd, terms: [terms], createdAt: instant)
        let resolved = try comparison(price("36"), .jobs([job.id], pay: .gross, hours: .terms), jobs: [job]).get()
        let rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.5"),
            provenance: .init(source: "Accepted", date: start))
        let ledger = try fixture.book([]).0
        let converted = try resolved.calculate(read: read(ledger), cutoff: fixture.day(9, 30), rates: [rate])
        #expect(converted?.workHours == ExactRational(try ExactDecimal("3.6")))
        #expect(try resolved.calculate(read: read(ledger), cutoff: fixture.day(9, 30)) == nil)
    }

    @Test("A missing cost, job, shift, term, reference hour, or rate names the gap")
    func workComparisonGaps() throws {
        let start = try fixture.day(9, 1)
        let job = try cafe()
        let entered = NativeWorkEarnings.entered(netPay: try fixture.money("1000"), paidHours: try ExactDecimal("160"))
        #expect(try comparison(nil, entered) == .failure(.cost))
        #expect(try comparison(.plan(UUID()), entered) == .failure(.unavailableCost))
        #expect(try comparison(.record(.init()), entered) == .failure(.unavailableCost))
        #expect(try comparison(price("10"), .jobs([], pay: .net, hours: .terms)) == .failure(.job))
        var archived = job
        archived.archived = true
        #expect(
            try comparison(price("10"), .jobs([job.id], pay: .net, hours: .terms), jobs: [archived])
                == .failure(.job))
        let empty = try FinancialDateRange(start: fixture.day(9, 12), end: fixture.day(9, 20))
        #expect(
            try comparison(price("10"), .jobs([job.id], pay: .net, hours: .shifts), jobs: [job], period: empty)
                == .failure(.shifts(job.id)))
        let early = try FinancialDateRange(start: fixture.day(8, 1), end: fixture.day(8, 30))
        #expect(
            try comparison(price("10"), .jobs([job.id], pay: .net, hours: .terms), jobs: [job], period: early)
                == .failure(.terms(job.id)))
        let piece = NativeJob(
            name: "Courier", currency: .eur,
            terms: [
                .init(
                    starts: start,
                    definition: try .init(
                        basis: .piece(try fixture.money("5"), unitName: "Delivery"),
                        adjustments: try .init(overtimeMultiplier: ExactDecimal("1"), userDeductionRate: .zero)))
            ], createdAt: instant)
        #expect(
            try comparison(price("10"), .jobs([piece.id], pay: .net, hours: .terms), jobs: [piece])
                == .failure(.referenceHours(piece.id)))
        let unpaid = NativeJob(
            name: "Volunteer", currency: .eur, terms: [try hourly(deduction: "1", from: start)], createdAt: instant)
        #expect(
            try comparison(price("10"), .jobs([unpaid.id], pay: .net, hours: .terms), jobs: [unpaid])
                == .failure(.rate(unpaid.id)))
    }

    @Test("The default cost is the first active purchase plan with a price, until inputs are saved")
    func workComparisonDefaultCost() throws {
        let event = NativePlan(
            name: "Trip", kind: .event, estimate: try fixture.money("900"), createdAt: instant, updatedAt: instant)
        let noPrice = NativePlan(name: "Desk", kind: .purchase, createdAt: instant, updatedAt: instant)
        let laptop = NativePlan(
            name: "Laptop", kind: .purchase, estimate: try fixture.money("1200"), createdAt: instant, updatedAt: instant
        )
        #expect(NativeWorkComparison.defaultCost([event, noPrice, laptop])?.name == "Laptop")
        #expect(NativeWorkComparison.defaultCost([event, noPrice]) == nil)
        let today = try fixture.day(9, 1)
        let job = try cafe()
        let untouched = NativeWorkComparison.inputs(saved: nil, plans: [event, laptop], jobs: [job], today: today)
        #expect(untouched?.cost == .plan(laptop.id))
        #expect(untouched?.earnings == .jobs([job.id], pay: .net, hours: .terms))
        #expect(NativeWorkComparison.inputs(saved: nil, plans: [noPrice], jobs: [], today: today)?.cost == nil)
        let saved = try NativeOverviewWorkInsight(
            cost: nil, earnings: .jobs([], pay: .gross, hours: .shifts), period: .init(start: today, end: today))
        #expect(NativeWorkComparison.inputs(saved: saved, plans: [laptop], jobs: [job], today: today) == saved)
    }

    @Test("A plan cost follows a correction of the plan price")
    func workComparisonPlanCorrection() throws {
        var plan = NativePlan(
            name: "Laptop", kind: .purchase, estimate: try fixture.money("72"), createdAt: instant, updatedAt: instant)
        let entered = NativeWorkEarnings.entered(netPay: try fixture.money("72"), paidHours: try ExactDecimal("8"))
        #expect(
            try hours(comparison(.plan(plan.id), entered, plans: [plan])) == ExactRational(ExactDecimal(integer: 8)))
        plan.estimate = try fixture.money("36")
        #expect(
            try hours(comparison(.plan(plan.id), entered, plans: [plan])) == ExactRational(ExactDecimal(integer: 4)))
        plan.archived = true
        #expect(try comparison(.plan(plan.id), entered, plans: [plan]) == .failure(.unavailableCost))
    }

    @Test("An inputs value refuses repeated jobs, a negative price, and nonpositive entered pay")
    func workComparisonInputValidation() throws {
        let day = try fixture.day(9, 1)
        let period = try FinancialDateRange(start: day, end: day)
        let id = EntityID<Job>()
        #expect(throws: DomainValidationError.self) {
            try NativeOverviewWorkInsight(
                cost: nil, earnings: .jobs([id, id], pay: .net, hours: .terms), period: period)
        }
        #expect(throws: DomainValidationError.self) {
            try NativeOverviewWorkInsight(
                cost: .price(name: "Desk", amount: try fixture.money("-1")),
                earnings: .jobs([], pay: .net, hours: .terms), period: period)
        }
        #expect(throws: DomainValidationError.self) {
            try NativeOverviewWorkInsight(
                cost: nil, earnings: .entered(netPay: try fixture.money("0"), paidHours: try ExactDecimal("1")),
                period: period)
        }
    }
}

struct NativeWorkComparisonRecordTests {
    @Test("A record cost is the purchase less its linked refunds")
    func recordCostIsNetOfRefunds() throws {
        let fixture = try NativeRecordFixture()
        let purchase = try fixture.event(.expense, "60", category: fixture.food)
        let base = try fixture.book([purchase])
        let refund = try NativePurchaseRefund.prepare(
            of: purchase, amount: fixture.eur("20"), on: fixture.day, read: fixture.base.read(base),
            stamp: (fixture.device, fixture.later))
        let book = try base.applying(refund, at: fixture.later).book
        let read = try fixture.base.read(book)
        let inputs = try NativeOverviewWorkInsight(
            cost: .record(purchase.id),
            earnings: .entered(netPay: fixture.eur("80"), paidHours: try ExactDecimal("8")),
            period: .init(start: fixture.day, end: fixture.day))
        let resolved = try NativeWorkComparison.resolve(inputs, jobs: [], plans: [], book: book, read: read).get()
        #expect(resolved.cost == (try fixture.eur("40")))
        let result = try resolved.calculate(read: read, cutoff: fixture.day)
        #expect(result?.workHours == ExactRational(ExactDecimal(integer: 4)))
        #expect(NativeWorkComparison.records([purchase.id, purchase.id, .init()], in: book).map(\.id) == [purchase.id])
        let rest = try NativePurchaseRefund.prepare(
            of: purchase, amount: fixture.eur("40"), on: fixture.day, read: read, stamp: (fixture.device, fixture.later)
        )
        let refunded = try book.applying(rest, at: fixture.later).book
        #expect(
            try NativeWorkComparison.resolve(
                inputs, jobs: [], plans: [], book: refunded, read: fixture.base.read(refunded)) == .failure(.refunded))
    }
}
