import Foundation
import Testing
@testable import VeyrandiCore

struct FundingEngineTests {
    @Test func acceptedAssignmentAdvancesOneReadGeneration() throws {
        let basis = try executionBasis()
        let records = try fundedRecords(basis: basis)
        let target = try #require(records.targets.first)
        let read = try FundingRead(basis: basis, cutoff: executionDay(), reportingCurrency: .eur, records: records)
        let run = try FundingEngine.evaluate(read: read, currentReadBasis: basis)
        var mutation = FundingMutation()
        let allocation = try FundingAllocation(
            metadata: RecordMetadata(spaceID: basis.spaceID),
            target: ScopedReference(spaceID: basis.spaceID, id: target.id),
            assignment: FundingAssignment(money: Money("200", currency: .eur)))
        mutation.allocations = [allocation]
        let accepted = try FundingEngine.accept(run: run, mutation: mutation, currentReadBasis: basis)
        #expect(accepted.basis.storeGeneration == (try basis.storeGeneration.advanced()))
        #expect(accepted.records.allocations.count == 2)
        #expect(run.read.records.allocations.count == 1)
    }
    @Test func partialProposalShowsShortageWithoutChangingRead() throws {
        let basis = try executionBasis()
        let records = try fundedRecords(basis: basis)
        let target = try #require(records.targets.first)
        let read = try FundingRead(basis: basis, cutoff: executionDay(), reportingCurrency: .eur, records: records)
        let run = try FundingEngine.evaluate(read: read, currentReadBasis: basis)
        let request = try FundingRequest(
            target: ScopedReference(spaceID: basis.spaceID, id: target.id), money: Money("250", currency: .eur),
            allowPartial: true)
        let plan = try FundingEngine.propose(run: run, requests: [request], currentReadBasis: basis)
        let proposal = try #require(plan.proposals.first)
        #expect(proposal.suggested == (try Money("200", currency: .eur)))
        #expect(proposal.shortage == (try Money("50", currency: .eur)))
        #expect(run.read.records.allocations == records.allocations)
    }
    @Test func effectiveUsesReleaseBackingOnce() throws {
        let basis = try executionBasis()
        var records = try fundedRecords(basis: basis, cash: "70", assigned: "50")
        let allocation = try #require(records.allocations.first)
        let use = try FundingUse(
            metadata: RecordMetadata(spaceID: basis.spaceID),
            allocation: ScopedReference(spaceID: basis.spaceID, id: allocation.id),
            money: Money("10", currency: .eur), kind: .released(confirmedProtectedRelease: true))
        records.uses = [use]
        let read = try FundingRead(basis: basis, cutoff: executionDay(), reportingCurrency: .eur, records: records)
        let run = try FundingEngine.evaluate(read: read, currentReadBasis: basis)
        #expect(run.assigned == (try Money("40", currency: .eur)))
        #expect(run.unassigned == (try Money("30", currency: .eur)))
    }
    @Test func emptyReadHasNoAvailableCash() throws {
        let basis = try executionBasis()
        let read = try FundingRead(
            basis: basis, cutoff: executionDay(), reportingCurrency: .eur)
        let run = try FundingEngine.evaluate(read: read, currentReadBasis: basis)
        #expect(run.isComplete)
        #expect(run.available.isZero)
    }

    @Test func signedEligibleBalancesAreNettedBeforeClamping() throws {
        let basis = try executionBasis()
        let metadata = try RecordMetadata(spaceID: basis.spaceID)
        let account = try Account(metadata: metadata, name: "Cash", type: .bank)
        let first = try AccountUnit(
            metadata: metadata, account: ScopedReference(spaceID: basis.spaceID, id: account.id), currency: .eur)
        let secondAccount = try Account(metadata: metadata, name: "Overdrawn", type: .cash)
        let second = try AccountUnit(
            metadata: metadata, account: ScopedReference(spaceID: basis.spaceID, id: secondAccount.id), currency: .eur)
        var records = FundingRecords()
        records.accounts = [account, secondAccount]
        records.units = [first, second]
        records.balances = [
            ScopedReference(spaceID: basis.spaceID, id: first.id): .anchored(try Money("100", currency: .eur)),
            ScopedReference(spaceID: basis.spaceID, id: second.id): .anchored(try Money("-30", currency: .eur)),
        ]
        let read = try FundingRead(
            basis: basis, cutoff: executionDay(), reportingCurrency: .eur, records: records)
        let run = try FundingEngine.evaluate(read: read, currentReadBasis: basis)
        #expect(run.available == (try Money("70", currency: .eur)))
        #expect(run.deficit.isZero)
    }
}

extension FundingEngineTests {
    @Test func manyAccountsAllocationsAndUsesKeepExactTotalsAndGaps() throws {
        let basis = try executionBasis()
        let metadata = try RecordMetadata(spaceID: basis.spaceID)
        var records = try fundedRecords(basis: basis, cash: "0", assigned: "1")
        records.allocations = []
        let target = ScopedReference(spaceID: basis.spaceID, id: try #require(records.targets.first).id)
        var sources: [ScopedReference<AccountUnit>] = []
        for index in 0...500 {
            let account = try Account(metadata: metadata, name: "Account \(index)", type: .bank)
            let unit = try AccountUnit(
                metadata: metadata, account: ScopedReference(spaceID: basis.spaceID, id: account.id), currency: .eur)
            let reference = ScopedReference(spaceID: basis.spaceID, id: unit.id)
            records.accounts.append(account)
            records.units.append(unit)
            guard index < 500 else { sources.append(reference); continue }
            records.balances[reference] = .anchored(try Money("10", currency: .eur))
            let allocation = try FundingAllocation(
                metadata: metadata, target: target,
                assignment: FundingAssignment(money: Money("8", currency: .eur), source: .accountUnit(reference)))
            records.allocations.append(allocation)
            for _ in 0..<3 {
                records.uses.append(
                    try FundingUse(
                        metadata: metadata, allocation: ScopedReference(spaceID: basis.spaceID, id: allocation.id),
                        money: Money("1", currency: .eur), kind: .released(confirmedProtectedRelease: false)))
            }
        }
        let run = try fundingRun(basis: basis, records: records)
        #expect(run.backing.count == 501)
        #expect(run.assigned == (try Money("2500", currency: .eur)))
        #expect(run.available == (try Money("5000", currency: .eur)))
        #expect(run.unassigned == (try Money("2500", currency: .eur)))
        #expect(run.outstanding.count == 500)
        let five = try Money("5", currency: .eur)
        #expect(run.outstanding.values.allSatisfy { $0 == five })
        #expect(run.shortage.isZero)
        #expect(run.gaps == [.balance(try #require(sources.first))])
    }
}

func executionBasis(spaceID: SpaceID = SpaceID()) throws -> CalculationReadBasis {
    try CalculationReadBasis(
        spaceID: spaceID, principal: EntityID(), storeID: UUID(), storeGeneration: .initial,
        accessRevision: AccessRevision(spaceID: spaceID, generation: .initial))
}

func executionDay(_ day: Int = 4) throws -> FinancialDate { try FinancialDate(year: 2026, month: 10, day: day) }

func fundedRecords(
    basis: CalculationReadBasis, cash: String = "500", assigned: String = "300"
) throws -> FundingRecords {
    let metadata = try RecordMetadata(spaceID: basis.spaceID)
    let account = try Account(metadata: metadata, name: "Bank", type: .bank)
    let unit = try AccountUnit(
        metadata: metadata, account: ScopedReference(spaceID: basis.spaceID, id: account.id), currency: .eur)
    let target = try FundingTarget(
        metadata: metadata, name: "Trip",
        definition: FundingDefinition(purpose: .plan, target: Money("600", currency: .eur)))
    let allocation = try FundingAllocation(
        metadata: metadata, target: ScopedReference(spaceID: basis.spaceID, id: target.id),
        assignment: FundingAssignment(money: Money(assigned, currency: .eur)))
    var records = FundingRecords()
    records.accounts = [account]
    records.units = [unit]
    let reference = ScopedReference(spaceID: basis.spaceID, id: unit.id)
    records.balances = [reference: .anchored(try Money(cash, currency: .eur))]
    records.targets = [target]
    records.allocations = [allocation]
    return records
}

extension FundingEngineTests {
    /// Pins the whole run for allocations that mix currencies, sources, gaps and uses. A change to how the engine
    /// totals remainders and reserves must keep every value. `MixedFundingBook` works out the expected values by hand.
    @Test func mixedAllocationsKeepTheirExactRun() throws {
        let book = try MixedFundingBook()
        let run = try FundingEngine.evaluate(read: book.read, currentReadBasis: book.read.basis)
        let value = { (amount: String) in ExactRational(try ExactDecimal(amount)) }
        #expect(run.backing.count == 3)
        #expect(
            Dictionary(uniqueKeysWithValues: run.backing.map { ($0.unit, $0.reportingAmount) }) == [
                book.cash: try value("30"), book.euro: try value("55"), book.savings: try value("1000"),
            ])
        #expect(run.excludedUnits == [book.card])
        #expect(run.netCash == MoneyCalculations.quantity(try Money("1085", currency: .usd)))
        #expect(run.available == (try Money("1085", currency: .usd)))
        #expect(run.deficit.isZero)
        // 100 + 37.50 + 66 + 5.50 + 8 + 3 + 7 + 10 + 5. The RUB reserves have no rate and count nowhere.
        #expect(run.assigned == (try Money("242", currency: .usd)))
        #expect(run.unassigned == (try Money("843", currency: .usd)))
        #expect(run.exactUnassigned == (try value("843")))
        // Each source keeps its own currency: cash 30 - 37.50, euro 50 - 60 EUR, savings untouched.
        #expect(
            run.sourceRemaining == [
                book.cash: try value("-7.5"), book.euro: try value("-10"), book.savings: try value("1000"),
            ])
        // The cash source is 7.50 USD short and the euro source 10 EUR, which is 11 USD.
        #expect(run.exactShortage == MoneyCalculations.quantity(try Money("18.5", currency: .usd)))
        #expect(run.shortage == (try Money("18.5", currency: .usd)))
        #expect(
            run.gaps == [
                .conversion(CurrencyPair(source: .rub, destination: .usd)), .ineligibleSource(book.card),
                .balance(book.idle),
            ])
        #expect(run.outstanding == book.outstanding)
        let coverage = run.actualCoverage.map {
            [$0.exactNative.value, $0.postedNative.value, ExactRational($0.limit.amount)]
        }
        #expect(coverage.count == 2)
        #expect(
            Set(coverage) == [
                [try value("10"), try value("10"), try value("10")], [try value("3"), try value("3"), try value("5")],
            ])
    }

    /// The reserve checks keep their order: a reserve without a rate is a gap before its source is read, and the first
    /// failing source fails the run.
    @Test func reserveSourceChecksKeepTheirOrder() throws {
        let basis = try executionBasis()
        let metadata = try RecordMetadata(spaceID: basis.spaceID)
        var records = try fundedRecords(basis: basis)
        let target = try #require(records.allocations.first).target
        let unit = ScopedReference(spaceID: basis.spaceID, id: try #require(records.units.first).id)
        let missing = ScopedReference<AccountUnit>(spaceID: basis.spaceID, id: EntityID())
        let reserve = { (source: ScopedReference<AccountUnit>) in
            try FundingAllocation(
                metadata: metadata, target: target,
                assignment: .init(money: Money("5", currency: .usd), source: .accountUnit(source)))
        }
        records.allocations = [try reserve(missing)]
        let run = try fundingRun(basis: basis, records: records)
        #expect(run.gaps == [.conversion(CurrencyPair(source: .usd, destination: .eur))])
        let rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.5"),
            provenance: .init(source: "Synthetic rate", date: executionDay()))
        records.rates = [rate]
        records.allocations = [try reserve(unit)]
        #expect(throws: DomainValidationError.currencyMismatch) { try fundingRun(basis: basis, records: records) }
        records.allocations = [try reserve(missing), try reserve(unit)]
        #expect(throws: DomainValidationError.missingReference("funding source")) {
            try fundingRun(basis: basis, records: records)
        }
    }
}

/// Synthetic funding records with hand-worked results. Balances: cash 30 USD, euro 50 EUR at 1.1 USD, savings
/// 1000 USD, a card that funding excludes, and a unit without a balance. The comment on each group gives its
/// remainder and its reserve in USD.
private struct MixedFundingBook {
    private static let trashed = LifecycleState.trashed(removedAt: Date(timeIntervalSince1970: 10))
    let base: FinancialEngineFixture
    let euro: ScopedReference<AccountUnit>
    let savings: ScopedReference<AccountUnit>
    let card: ScopedReference<AccountUnit>
    let idle: ScopedReference<AccountUnit>
    private(set) var records = FundingRecords()
    private(set) var outstanding: [EntityID<FundingAllocation>: Money] = [:]
    private let envelope: ScopedReference<FundingTarget>
    var cash: ScopedReference<AccountUnit> { base.reference }
    var read: FundingRead {
        get throws { try FundingRead(basis: base.basis, cutoff: base.day, reportingCurrency: .usd, records: records) }
    }

    init() throws {
        base = try FinancialEngineFixture()
        let space = base.metadata.spaceID
        let target = try FundingTarget(metadata: base.metadata, name: "Envelope", definition: .init(purpose: .envelope))
        envelope = .init(spaceID: space, id: target.id)
        records.targets = [target]
        records.accounts = [base.account]
        records.units = [base.unit]
        records.balances[base.reference] = .anchored(try Money("30", currency: .usd))
        euro = try Self.unit(.bank, .eur, balance: "50", into: &records, metadata: base.metadata)
        savings = try Self.unit(.savings, .usd, balance: "1000", into: &records, metadata: base.metadata)
        card = try Self.unit(.credit, .usd, balance: "-100", into: &records, metadata: base.metadata)
        idle = try Self.unit(.cash, .usd, balance: nil, into: &records, metadata: base.metadata)
        let rate = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("1.1"),
            provenance: .init(source: "Synthetic rate", date: base.day))
        records.rates = [rate]
        try addSourceGroups()
        try addUseGroups()
    }

    private mutating func addSourceGroups() throws {
        // 40 pool reserves: 2.50 each, 100. One has a trashed use, which changes nothing.
        let pool = try group(40, "2.50", .usd, .pool)
        try use(pool[0], "1", .released(confirmedProtectedRelease: false), state: Self.trashed)
        // 30 cash reserves of 1.50 that each released 0.25: 1.25 each, 37.50, drawn from 30 USD of cash.
        for allocation in try group(30, "1.50", .usd, .accountUnit(cash)) {
            try use(allocation, "0.25", .released(confirmedProtectedRelease: false))
        }
        _ = try group(20, "3", .eur, .accountUnit(euro))  // 3 EUR each, 66, drawn from 50 EUR.
        _ = try group(10, "0.50", .eur, .pool)  // 0.50 EUR each, 5.50.
        _ = try group(5, "7", .rub, .pool)  // 7 RUB each, a conversion gap.
        _ = try group(4, "2", .usd, .accountUnit(card))  // 2 each, 8, an ineligible source gap.
        _ = try group(3, "1", .usd, .accountUnit(idle))  // 1 each, 3, a balance gap.
        // A trashed allocation has no remainder.
        records.allocations.append(
            try FundingAllocation(
                metadata: .fixture(
                    spaceID: base.metadata.spaceID, createdAt: base.metadata.createdAt, state: Self.trashed),
                target: envelope, assignment: .init(money: Money("50", currency: .usd))))
    }

    private mutating func addUseGroups() throws {
        let space = base.metadata.spaceID
        // Fully consumed by a 10 expense on the cutoff day: 0.
        let consumed = try group(1, "10", .usd, .pool)[0]
        let whole = try expense("10", on: base.day)
        try use(consumed, "10", .consumed(whole))
        // Consumed 3 of a 5 expense on the cutoff day and 4 of an expense after it: 7, because the later use has no
        // effect at the cutoff.
        let partly = try group(1, "10", .usd, .pool)[0]
        let current = try expense("5", on: base.day)
        let later = try expense("4", on: base.day.adding(days: 1))
        try use(partly, "3", .consumed(current))
        try use(partly, "4", .consumed(later), counts: false)
        // Two reserves of 5 reassigned whole to a second target: 0 each, and 5 each at the destinations, 10.
        let second = try FundingTarget(metadata: base.metadata, name: "Second", definition: .init(purpose: .plan))
        records.targets.append(second)
        let destination = ScopedReference(spaceID: space, id: second.id)
        for allocation in try group(2, "5", .usd, .pool) {
            let moved = try use(allocation, "5", .reassigned(destination, confirmedProtectedRelease: false))
            let target = try FundingAllocation(
                metadata: base.metadata, target: destination, assignment: .init(money: Money("5", currency: .usd)))
            records.allocations.append(target)
            records.reassignments.append(.init(use: moved.id, destination: target.id))
            outstanding[target.id] = try Money("5", currency: .usd)
        }
        // A protected reserve of 6 with a confirmed release of 1: 5.
        let protected = try FundingAllocation(
            metadata: base.metadata, target: envelope,
            assignment: .init(money: Money("6", currency: .usd), protected: true))
        records.allocations.append(protected)
        outstanding[protected.id] = try Money("6", currency: .usd)
        try use(protected, "1", .released(confirmedProtectedRelease: true))
    }

    /// Adds `count` allocations of `amount` and records each one as unchanged.
    private mutating func group(
        _ count: Int, _ amount: String, _ currency: Currency, _ source: FundingSource
    ) throws -> [FundingAllocation] {
        let allocations = try (0..<count).map { _ in
            try FundingAllocation(
                metadata: base.metadata, target: envelope,
                assignment: .init(money: Money(amount, currency: currency), source: source))
        }
        records.allocations += allocations
        for allocation in allocations { outstanding[allocation.id] = allocation.assignment.money }
        return allocations
    }

    /// Adds a use. A use that `counts` and is active lowers the expected remainder by its amount.
    @discardableResult private mutating func use(
        _ allocation: FundingAllocation, _ amount: String, _ kind: FundingUseKind,
        state: LifecycleState = .active, counts: Bool = true
    ) throws -> FundingUse {
        let money = try Money(amount, currency: allocation.assignment.money.currency)
        let use = try FundingUse(
            metadata: .fixture(spaceID: base.metadata.spaceID, createdAt: base.metadata.createdAt, state: state),
            allocation: .init(spaceID: base.metadata.spaceID, id: allocation.id), money: money, kind: kind)
        records.uses.append(use)
        if counts, state.hasFinancialEffect, let current = outstanding[allocation.id] {
            outstanding[allocation.id] = try current.subtracting(money)
        }
        return use
    }

    private mutating func expense(_ amount: String, on day: FinancialDate) throws -> ScopedReference<EventComponent> {
        let event = try base.expense(amount, on: day)
        records.events.append(event)
        return .init(spaceID: base.metadata.spaceID, id: try #require(event.components.first).id)
    }

    private static func unit(
        _ type: AccountType, _ currency: Currency, balance: String?, into records: inout FundingRecords,
        metadata: RecordMetadata
    ) throws -> ScopedReference<AccountUnit> {
        let account = try Account(metadata: metadata, name: "Synthetic \(type.rawValue)", type: type)
        let unit = try AccountUnit(
            metadata: metadata, account: .init(spaceID: metadata.spaceID, id: account.id), currency: currency)
        let reference = ScopedReference(spaceID: metadata.spaceID, id: unit.id)
        records.accounts.append(account)
        records.units.append(unit)
        if let balance { records.balances[reference] = .anchored(try Money(balance, currency: currency)) }
        return reference
    }

}
