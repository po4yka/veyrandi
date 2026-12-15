import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeAgentPlanToolsTests {
    @Test func plansHoldTheBudgetTheGoalAndTheOpenPayments() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, category) = try await fixture.setUp()
        try await fixture.populateReadSections(unit: unit)
        try await fixture.expense("12.50", day: 27, unit: unit, category: category)
        try await assign("30", in: fixture)
        let server = fixture.server()
        let plans = try #require(try await NativeAgentFixture.call(server, "plans").value)
        #expect(plans["today"] == "2026-11-27")
        #expect(plans["through"] == "2026-12-27")
        let budget = try #require(plans["budgets"]?.items?.first)
        #expect(budget["name"] == "Food")
        #expect(budget["from"] == "2026-11-27")
        #expect(budget["through"] == "2026-12-10")
        #expect(budget["limit"] == "150")
        #expect(budget["spent"] == "12.5")
        #expect(budget["remaining"] == "137.5")
        #expect(budget["reason"] == .null)
        let goal = try #require(plans["goals"]?.items?.first)
        #expect(goal["name"] == "Trip")
        #expect(goal["target"] == "150")
        #expect(goal["saved"] == "30")
        #expect(goal["needed"] == "120")
        #expect(goal["percent"] == "20")
        #expect(goal["reason"] == .null)
        let payments = try #require(plans["payments"]?.items)
        #expect(payments.filter { $0["name"] == "Rent" }.map { $0["date"] } == ["2026-11-27", "2026-12-27"])
        #expect(payments.allSatisfy { $0["status"] == "planned" })
        #expect(payments.first?["amount"] == "100")
        #expect(payments.first?["currency"] == "EUR")
        let schema = try #require(try await NativeAgentFixture.schemas(server)["plans"])
        #expect(NativeAgentFixture.conforms(plans, to: schema))
    }

    @Test func theDateRangeSelectsSubscriptionChargesAndOverduePayments() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        try await fixture.populateReadSections(unit: unit)
        let later = try await NativeAgentFixture.call(
            fixture.server(), "plans", #"{"from":"2027-01-15","through":"2027-01-15"}"#)
        let charge = try #require(later.value?["payments"]?.items?.first)
        #expect(charge["kind"] == "subscription")
        #expect(charge["name"] == "Annual service")
        #expect(charge["amount"] == "120")
        let read = try await fixture.repository.read(spaceID: fixture.space)
        let past = try NativeRepeatingPaymentInput(
            spaceID: fixture.space, name: "Phone", amount: Money("20", currency: .eur), isEstimate: true,
            account: .init(spaceID: fixture.space, id: unit.id), category: nil, note: nil,
            schedule: .monthly(every: 1, day: 20), missingDay: .lastValidDay,
            start: FinancialDate(year: 2026, month: 11, day: 20), timeZoneIdentifier: "UTC")
        let saved = try NativeOccurrenceCommands.save(
            past, read: read,
            stamp: .init(operationID: UUID(), deviceID: NativeAgentFixture.device, instant: NativeAgentFixture.instant))
        _ = try await fixture.repository.commit(
            saved.command, expectedBasis: saved.expectedBasis, at: NativeAgentFixture.instant)
        let earlier = try await NativeAgentFixture.call(
            fixture.server(), "plans", #"{"from":"2026-11-01","through":"2026-11-26"}"#)
        let payments = try #require(earlier.value?["payments"]?.items)
        #expect(payments.map { $0["name"] } == ["Phone"])
        #expect(payments.first?["status"] == "overdue")
        #expect(payments.first?["estimated"] == true)
        #expect(payments.first?["kind"] == "payment")
    }

    @Test func aPlannedIncomeHasItsOwnKind() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        var salary = try NativeRepeatingPaymentInput(
            spaceID: fixture.space, name: "Salary", amount: Money("2000", currency: .eur), isEstimate: false,
            account: .init(spaceID: fixture.space, id: unit.id), category: nil, note: nil,
            schedule: .monthly(every: 1, day: 1), missingDay: .lastValidDay,
            start: FinancialDate(year: 2026, month: 12, day: 1), timeZoneIdentifier: "UTC")
        salary.direction = .receivable
        let saved = try NativeOccurrenceCommands.save(
            salary, read: try await fixture.repository.read(spaceID: fixture.space),
            stamp: .init(operationID: UUID(), deviceID: NativeAgentFixture.device, instant: NativeAgentFixture.instant))
        _ = try await fixture.repository.commit(
            saved.command, expectedBasis: saved.expectedBasis, at: NativeAgentFixture.instant)
        let plans = try await NativeAgentFixture.call(fixture.server(), "plans").value
        let payments = try #require(plans?["payments"]?.items)
        #expect(payments.map { $0["name"] } == ["Salary"])
        #expect(payments.first?["kind"] == "income")
        #expect(payments.first?["amount"] == "2000")
    }

    @Test func aBudgetWithAnAbsentRateHoldsNoNumbersAndStatesTheReason() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let dollars = try await fixture.addAccount("Travel card", currency: .usd)
        try await fixture.populateReadSections(unit: unit)
        try await fixture.expense("25", day: 27, unit: dollars)
        let plans = try #require(try await NativeAgentFixture.call(fixture.server(), "plans").value)
        let budget = try #require(plans["budgets"]?.items?.first)
        #expect(budget["spent"] == .null)
        #expect(budget["remaining"] == .null)
        #expect(budget["reason"]?.text?.contains("USD") == true)
    }

    @Test func anEmptyBookHoldsNoPlansAndAWrongRangeNamesItsFields() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let server = fixture.server()
        let plans = try #require(try await NativeAgentFixture.call(server, "plans").value)
        for field in ["budgets", "goals", "payments"] { #expect(plans[field] == []) }
        let longest = try await NativeAgentFixture.call(
            server, "plans", #"{"from":"2026-11-27","through":"2027-11-28"}"#)
        #expect(longest.value?["through"] == "2027-11-28")
        for arguments in [
            #"{"from":"2026-12-02","through":"2026-12-01"}"#, #"{"from":"2026-11-27","through":"2027-11-29"}"#,
        ] {
            let error = try await NativeAgentFixture.call(server, "plans", arguments).failure
            #expect(error?["code"] == "invalid")
            #expect(error?["items"] == ["from", "through"])
        }
    }

    @Test func aGoalWithoutATargetAmountStatesTheReason() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        _ = try await fixture.setUp()
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: NativeAgentFixture.instant)
        let target = try FundingTarget(metadata: metadata, name: "Someday", definition: .init(purpose: .goal))
        let goal = try SavingsGoal(metadata: metadata, target: .init(spaceID: fixture.space, id: target.id))
        let read = try await fixture.repository.read(spaceID: fixture.space)
        _ = try await fixture.repository.commit(
            LedgerCommand(
                identity: .init(payloadDigest: "open goal"), operations: [.fundingTarget(target), .goal(goal)],
                authorDeviceID: NativeAgentFixture.device),
            expectedBasis: read.basis, at: NativeAgentFixture.instant)
        let server = fixture.server()
        let plans = try #require(try await NativeAgentFixture.call(server, "plans").value)
        let row = try #require(plans["goals"]?.items?.first)
        #expect(row["saved"] == .null)
        #expect(row["reason"] == "The goal has no target amount.")
        let schema = try #require(try await NativeAgentFixture.schemas(server)["plans"])
        #expect(NativeAgentFixture.conforms(plans, to: schema))
    }

    private func assign(_ amount: String, in fixture: NativeAgentFixture) async throws {
        let read = try await fixture.repository.read(spaceID: fixture.space)
        let goal = try #require(read.ledger.planning.goals.first)
        let allocation = try FundingAllocation(
            metadata: RecordMetadata(spaceID: fixture.space, createdAt: NativeAgentFixture.instant),
            target: goal.target, assignment: .init(money: Money(amount, currency: .eur), source: .pool))
        let cutoff = try #require(try DomainTimeZone.day(of: NativeAgentFixture.instant, in: "UTC"))
        let review = try ReceivedCashAssignment(
            basis: read.basis, cutoff: cutoff, currency: .eur, allocation: allocation,
            timeZoneIdentifier: "UTC")
        _ = try await fixture.repository.commit(
            LedgerCommand(
                identity: .init(payloadDigest: "assign"), operations: [.receivedCashAssignment(review)],
                authorDeviceID: NativeAgentFixture.device),
            expectedBasis: read.basis, at: NativeAgentFixture.instant)
    }
}
