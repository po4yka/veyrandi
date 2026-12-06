import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

extension NativeLifeRecordsTests {
    private func branchResolve(
        _ cost: NativeWorkCost?, _ earnings: NativeWorkEarnings, jobs: [NativeJob] = [],
        plans: [NativePlan] = [], book: LedgerBook?,
        period: FinancialDateRange? = nil
    ) throws -> Result<NativeWorkResolved, NativeWorkGap> {
        let ledger = try fixture.book([]).0
        let dates = try period ?? FinancialDateRange(start: fixture.day(9, 1), end: fixture.day(9, 15))
        return try NativeWorkComparison.resolve(
            .init(cost: cost, earnings: earnings, period: dates), jobs: jobs, plans: plans, book: book,
            read: read(ledger))
    }

    private func branchPrice() throws -> NativeWorkCost {
        .price(name: "Synthetic laptop", amount: try fixture.money("10"))
    }

    private func branchJob(shifts: [NativeShift], terms: NativeJobTerms) -> NativeJob {
        var job = NativeJob(name: "Cafe", currency: .eur, terms: [terms], createdAt: instant)
        job.shifts = shifts
        return job
    }

    @Test("A gap names its job only when it belongs to a job")
    func workBranchGapJob() {
        let id = EntityID<Job>()
        #expect(NativeWorkGap.shifts(id).job == id)
        #expect(NativeWorkGap.terms(id).job == id)
        #expect(NativeWorkGap.referenceHours(id).job == id)
        #expect(NativeWorkGap.rate(id).job == id)
        #expect(NativeWorkGap.cost.job == nil)
        #expect(NativeWorkGap.unavailableCost.job == nil)
        #expect(NativeWorkGap.refunded.job == nil)
        #expect(NativeWorkGap.job.job == nil)
    }

    @Test("A basis shows its exact rate an hour, and marks a rounded one")
    func workBranchShownPerHour() throws {
        let exact = NativeWorkBasis(
            job: nil, name: "", earnings: try fixture.money("1000"), hours: ExactRational(try ExactDecimal("160")),
            share: .one)
        #expect(try exact.perHour() == ExactRational(try ExactDecimal("6.25")))
        let shownExact = try #require(exact.shownPerHour)
        #expect(shownExact.money == (try fixture.money("6.25")))
        #expect(!shownExact.isRounded)
        let thirds = NativeWorkBasis(
            job: nil, name: "", earnings: try fixture.money("100"), hours: ExactRational(try ExactDecimal("3")),
            share: .one)
        let shownThirds = try #require(thirds.shownPerHour)
        #expect(shownThirds.money == (try fixture.money("33.33")))
        #expect(shownThirds.isRounded)
    }

    @Test("A basis with no hours shows no rate")
    func workBranchNoHours() throws {
        let none = NativeWorkBasis(
            job: nil, name: "", earnings: try fixture.money("100"), hours: .zero, share: .one)
        #expect(none.shownPerHour == nil)
    }

    @Test("Entered pay is net and observed; stated terms follow the chosen pay basis")
    func workBranchPayAndStated() throws {
        let book = try fixture.book([]).0
        let entered = NativeWorkEarnings.entered(netPay: try fixture.money("100"), paidHours: try ExactDecimal("10"))
        let enteredResolved = try branchResolve(branchPrice(), entered, book: book).get()
        #expect(enteredResolved.pay == .net)
        #expect(!enteredResolved.isStated)
        let job = branchJob(shifts: [], terms: try hourly(from: fixture.day(9, 1)))
        let stated = try branchResolve(
            branchPrice(), .jobs([job.id], pay: .gross, hours: .terms), jobs: [job], book: book
        ).get()
        #expect(stated.pay == .gross)
        #expect(stated.isStated)
        let statedNet = try branchResolve(
            branchPrice(), .jobs([job.id], pay: .net, hours: .terms), jobs: [job], book: book
        ).get()
        #expect(statedNet.pay == .net)
        #expect(statedNet.isStated)
    }

    @Test("A record cost needs a book, and an income record is no purchase")
    func workBranchRecordCostGaps() throws {
        let entered = NativeWorkEarnings.entered(netPay: try fixture.money("100"), paidHours: try ExactDecimal("10"))
        let (book, events) = try fixture.book([.init(amount: "70.00", day: try fixture.day(9, 20), purpose: .income)])
        #expect(try branchResolve(.record(events[0]), entered, book: nil) == .failure(.unavailableCost))
        #expect(try branchResolve(.record(events[0]), entered, book: book) == .failure(.unavailableCost))
    }

    @Test("Shifts before the first pay terms name the terms gap")
    func workBranchShiftsBeforeTerms() throws {
        let job = branchJob(
            shifts: [.init(details: try shift(10, from: 8, to: 16))], terms: try hourly(from: fixture.day(9, 12)))
        let outcome = try branchResolve(
            branchPrice(), .jobs([job.id], pay: .net, hours: .shifts), jobs: [job], book: try fixture.book([]).0)
        #expect(outcome == .failure(.terms(job.id)))
    }

    @Test("Shifts that earn nothing net name the rate gap, and gross still counts them")
    func workBranchShiftsWithoutNetPay() throws {
        let job = branchJob(
            shifts: [.init(details: try shift(10, from: 8, to: 16))],
            terms: try hourly(deduction: "1", from: fixture.day(9, 1)))
        let book = try fixture.book([]).0
        let net = try branchResolve(branchPrice(), .jobs([job.id], pay: .net, hours: .shifts), jobs: [job], book: book)
        #expect(net == .failure(.rate(job.id)))
        let gross = try branchResolve(
            branchPrice(), .jobs([job.id], pay: .gross, hours: .shifts), jobs: [job], book: book
        ).get()
        #expect(gross.bases.map(\.earnings) == [try fixture.money("80.00")])
    }

    @Test("A removed shift is left out of the observed pay and hours")
    func workBranchRemovedShift() throws {
        let job = branchJob(
            shifts: [
                .init(details: try shift(10, from: 8, to: 16)),
                .init(details: try shift(11, from: 8, to: 16), removedAt: instant),
            ], terms: try hourly(from: fixture.day(9, 1)))
        let resolved = try branchResolve(
            branchPrice(), .jobs([job.id], pay: .net, hours: .shifts), jobs: [job], book: try fixture.book([]).0
        ).get()
        #expect(resolved.bases.map(\.earnings) == [try fixture.money("72.00")])
        #expect(resolved.paidHours == ExactRational(ExactDecimal(integer: 8)))
        let onlyRemoved = branchJob(
            shifts: [.init(details: try shift(10, from: 8, to: 16), removedAt: instant)],
            terms: try hourly(from: fixture.day(9, 1)))
        let outcome = try branchResolve(
            branchPrice(), .jobs([onlyRemoved.id], pay: .net, hours: .shifts), jobs: [onlyRemoved],
            book: try fixture.book([]).0)
        #expect(outcome == .failure(.shifts(onlyRemoved.id)))
    }

    @Test("Default inputs leave out archived jobs and keep at most 32")
    func workBranchDefaultJobs() throws {
        var jobs = (0..<40).map { NativeJob(name: "Job \($0)", currency: .eur, createdAt: instant) }
        jobs[0].archived = true
        let today = try fixture.day(9, 1)
        let inputs = try #require(NativeWorkComparison.inputs(saved: nil, plans: [], jobs: jobs, today: today))
        #expect(inputs.earnings == .jobs(jobs[1...32].map(\.id), pay: .net, hours: .terms))
    }

    @Test("Observed pay in another currency needs an accepted rate to give work hours")
    func workBranchObservedForeignPay() throws {
        let terms = try NativeJobTerms(
            starts: fixture.day(9, 1),
            definition: .init(
                basis: .hourly(Money("10", currency: .usd)),
                adjustments: .init(overtimeMultiplier: ExactDecimal("1"), userDeductionRate: .zero)))
        var job = NativeJob(name: "Remote", currency: .usd, terms: [terms], createdAt: instant)
        job.shifts = [.init(details: try shift(10, from: 8, to: 16))]
        let ledger = try fixture.book([]).0
        let resolved = try branchResolve(
            .price(name: "Synthetic laptop", amount: try fixture.money("20")),
            .jobs([job.id], pay: .net, hours: .shifts), jobs: [job], book: ledger
        ).get()
        #expect(resolved.bases.map(\.earnings) == [try Money("80", currency: .usd)])
        #expect(try resolved.calculate(read: read(ledger), cutoff: fixture.day(9, 30)) == nil)
        let rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.5"),
            provenance: .init(source: "Accepted", date: fixture.day(9, 1)))
        let result = try #require(
            try resolved.calculate(read: read(ledger), cutoff: fixture.day(9, 30), rates: [rate]))
        #expect(result.workHours == ExactRational(ExactDecimal(integer: 4)))
        #expect(result.incomePeriods == ExactRational(try ExactDecimal("0.5")))
    }

    @Test("Observed pay of two jobs gives one basis for each and the sum of their paid hours")
    func workBranchObservedTwoJobs() throws {
        let first = branchJob(
            shifts: [.init(details: try shift(10, from: 8, to: 16))], terms: try hourly(from: fixture.day(9, 1)))
        let second = branchJob(
            shifts: [.init(details: try shift(11, from: 8, to: 12))], terms: try hourly(from: fixture.day(9, 1)))
        let resolved = try branchResolve(
            branchPrice(), .jobs([first.id, second.id], pay: .net, hours: .shifts), jobs: [first, second],
            book: try fixture.book([]).0
        ).get()
        #expect(resolved.bases.map(\.job) == [first.id, second.id])
        #expect(resolved.bases.map(\.earnings) == [try fixture.money("72.00"), try fixture.money("36.00")])
        #expect(resolved.paidHours == ExactRational(ExactDecimal(integer: 12)))
    }

    @Test("A plan with a zero price is no cost")
    func workBranchZeroPricePlan() throws {
        let plan = NativePlan(
            name: "Free", kind: .purchase, estimate: try fixture.money("0"), createdAt: instant, updatedAt: instant)
        let outcome = try branchResolve(
            .plan(plan.id), .entered(netPay: try fixture.money("100"), paidHours: try ExactDecimal("10")),
            plans: [plan], book: try fixture.book([]).0)
        #expect(outcome == .failure(.unavailableCost))
    }

    @Test("The default cost skips an archived plan and a zero price")
    func workBranchDefaultCostSkips() throws {
        var archived = NativePlan(
            name: "Old", kind: .purchase, estimate: try fixture.money("500"), createdAt: instant, updatedAt: instant)
        archived.archived = true
        let zero = NativePlan(
            name: "Free", kind: .purchase, estimate: try fixture.money("0"), createdAt: instant, updatedAt: instant)
        let valid = NativePlan(
            name: "Chair", kind: .purchase, estimate: try fixture.money("90"), createdAt: instant, updatedAt: instant)
        #expect(NativeWorkComparison.defaultCost([archived, zero, valid])?.name == "Chair")
        #expect(NativeWorkComparison.defaultCost([archived, zero]) == nil)
    }

    @Test("A piece rate with reference hours gives its pay and hours")
    func workBranchPieceWithReferenceHours() throws {
        let job = NativeJob(
            name: "Courier", currency: .eur,
            terms: [
                .init(
                    starts: try fixture.day(9, 1),
                    definition: try .init(
                        basis: .piece(try fixture.money("5"), unitName: "Delivery"),
                        adjustments: try .init(overtimeMultiplier: ExactDecimal("1"), userDeductionRate: .zero)),
                    referenceHours: try ExactDecimal("10"))
            ], createdAt: instant)
        let ledger = try fixture.book([]).0
        let resolved = try branchResolve(
            .price(name: "Synthetic laptop", amount: try fixture.money("10")),
            .jobs([job.id], pay: .net, hours: .terms), jobs: [job], book: ledger
        ).get()
        let basis = try #require(resolved.bases.first)
        #expect(basis.earnings == (try fixture.money("5")))
        #expect(basis.hours == ExactRational(ExactDecimal(integer: 10)))
        #expect(basis.share == .one)
        let result = try #require(try resolved.calculate(read: read(ledger), cutoff: fixture.day(9, 30)))
        #expect(result.workHours == ExactRational(ExactDecimal(integer: 20)))
    }
}
