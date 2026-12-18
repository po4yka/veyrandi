import Foundation
import Testing
import VeyrandiCore

struct FundingAcceptanceOtherCurrencyTests {
    @Test(arguments: [FundingPurpose.envelope, .goal])
    func anAmountInAnotherCurrencyWithNoRateDoesNotBlockASetAside(purpose: FundingPurpose) throws {
        let book = try Book(purpose: purpose)
        let run = try fundingRun(basis: book.basis, records: book.records)
        #expect(run.gaps == [.conversion(CurrencyPair(source: .usd, destination: .eur))])
        #expect(run.unassigned == (try Money("200", currency: .eur)))

        let read = try FundingEngine.accept(
            run: run, mutation: book.setAside("50", .eur), currentReadBasis: book.basis)
        let after = try FundingEngine.evaluate(read: read, currentReadBasis: read.basis)
        #expect(after.gaps == run.gaps)
        #expect(after.assigned == (try Money("350", currency: .eur)))
        #expect(after.unassigned == (try Money("150", currency: .eur)))
        #expect(after.shortage.isZero)
    }

    @Test func theUncountedAmountNeverRaisesWhatIsAvailable() throws {
        let book = try Book(purpose: .envelope)
        let run = try fundingRun(basis: book.basis, records: book.records)
        #expect(throws: DomainValidationError.outOfRange("funding shortage")) {
            try FundingEngine.accept(run: run, mutation: book.setAside("250", .eur), currentReadBasis: book.basis)
        }
    }

    @Test func aNegativeBalanceWithNoRateStillRefusesASetAside() throws {
        var book = try Book(purpose: .envelope)
        let dollars = try #require(book.records.units.last)
        book.records.balances[ScopedReference(spaceID: book.basis.spaceID, id: dollars.id)] = .anchored(
            try Money("-300", currency: .usd))
        let run = try fundingRun(basis: book.basis, records: book.records)
        #expect(throws: DomainValidationError.invalidState("incomplete funding backing")) {
            try FundingEngine.accept(run: run, mutation: book.setAside("50", .eur), currentReadBasis: book.basis)
        }
    }

    @Test func moneySetAsideInTheCurrencyWithNoRateMustBeCoveredByThatCurrency() throws {
        var book = try Book(purpose: .envelope)
        let metadata = try RecordMetadata(spaceID: book.basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        let target = try #require(book.records.targets.first)
        let held = try FundingAllocation(
            metadata: metadata, target: ScopedReference(spaceID: book.basis.spaceID, id: target.id),
            assignment: FundingAssignment(money: Money("1000", currency: .usd)))
        book.records.allocations.append(held)
        let covered = try fundingRun(basis: book.basis, records: book.records)
        _ = try FundingEngine.accept(
            run: covered, mutation: book.setAside("50", .eur), currentReadBasis: book.basis)

        let dollars = try #require(book.records.units.last)
        book.records.balances[ScopedReference(spaceID: book.basis.spaceID, id: dollars.id)] = .anchored(
            try Money("0", currency: .usd))
        let spent = try fundingRun(basis: book.basis, records: book.records)
        #expect(throws: DomainValidationError.invalidState("incomplete funding backing")) {
            try FundingEngine.accept(run: spent, mutation: book.setAside("50", .eur), currentReadBasis: book.basis)
        }
    }

    @Test(arguments: [(AccountType.credit, "1000"), (.bank, "100")])
    func moneySetAsideFromOneAccountWithNoRateMustBeCoveredByThatAccount(type: AccountType, cash: String) throws {
        var book = try Book(purpose: .envelope)
        let metadata = try RecordMetadata(spaceID: book.basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        let account = try Account(metadata: metadata, name: "Second", type: type)
        let unit = try AccountUnit(
            metadata: metadata, account: ScopedReference(spaceID: book.basis.spaceID, id: account.id), currency: .usd)
        let reference = ScopedReference(spaceID: book.basis.spaceID, id: unit.id)
        let target = try #require(book.records.targets.first)
        book.records.accounts.append(account)
        book.records.units.append(unit)
        book.records.balances[reference] = .anchored(try Money(cash, currency: .usd))
        book.records.allocations.append(
            try FundingAllocation(
                metadata: metadata, target: ScopedReference(spaceID: book.basis.spaceID, id: target.id),
                assignment: FundingAssignment(
                    money: Money("500", currency: .usd), source: .accountUnit(reference))))
        let run = try fundingRun(basis: book.basis, records: book.records)
        #expect(throws: DomainValidationError.invalidState("incomplete funding backing")) {
            try FundingEngine.accept(run: run, mutation: book.setAside("50", .eur), currentReadBasis: book.basis)
        }
    }

    @Test func anOverdrawnAccountWithNoRateDoesNotBlockWhenItsCurrencyIsCovered() throws {
        var book = try Book(purpose: .envelope)
        let metadata = try RecordMetadata(spaceID: book.basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        let account = try Account(metadata: metadata, name: "Overdrawn", type: .bank)
        let unit = try AccountUnit(
            metadata: metadata, account: ScopedReference(spaceID: book.basis.spaceID, id: account.id), currency: .usd)
        book.records.accounts.append(account)
        book.records.units.append(unit)
        book.records.balances[ScopedReference(spaceID: book.basis.spaceID, id: unit.id)] = .anchored(
            try Money("-50", currency: .usd))
        let run = try fundingRun(basis: book.basis, records: book.records)
        _ = try FundingEngine.accept(run: run, mutation: book.setAside("50", .eur), currentReadBasis: book.basis)
    }

    @Test func aSetAsideInTheCurrencyWithNoRateIsStillRefused() throws {
        let book = try Book(purpose: .envelope)
        let run = try fundingRun(basis: book.basis, records: book.records)
        #expect(throws: DomainValidationError.invalidState("incomplete funding backing")) {
            try FundingEngine.accept(run: run, mutation: book.setAside("10", .usd), currentReadBasis: book.basis)
        }
    }

    @Test func aMissingBalanceStillRefusesASetAside() throws {
        var book = try Book(purpose: .envelope)
        let metadata = try RecordMetadata(spaceID: book.basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        let idle = try Account(metadata: metadata, name: "Idle", type: .bank)
        book.records.accounts.append(idle)
        book.records.units.append(
            try AccountUnit(
                metadata: metadata, account: ScopedReference(spaceID: book.basis.spaceID, id: idle.id),
                currency: .eur))
        let run = try fundingRun(basis: book.basis, records: book.records)
        #expect(run.gaps.count == 2)
        #expect(throws: DomainValidationError.invalidState("incomplete funding backing")) {
            try FundingEngine.accept(run: run, mutation: book.setAside("50", .eur), currentReadBasis: book.basis)
        }
    }

    @Test func aMoveOfMoneyStillNeedsEveryRate() throws {
        let book = try Book(purpose: .envelope)
        let run = try fundingRun(basis: book.basis, records: book.records)
        let stored = try #require(book.records.allocations.first)
        var release = FundingMutation()
        release.uses = [
            try FundingUse(
                metadata: RecordMetadata(spaceID: book.basis.spaceID, createdAt: Date(timeIntervalSince1970: 0)),
                allocation: ScopedReference(spaceID: book.basis.spaceID, id: stored.id),
                money: Money("10", currency: .eur), kind: .released(confirmedProtectedRelease: false))
        ]
        #expect(throws: DomainValidationError.invalidState("incomplete funding backing")) {
            try FundingEngine.accept(run: run, mutation: release, currentReadBasis: book.basis)
        }
    }

    @Test func aProposalCountsOnlyTheBudgetCurrencyWhenAnotherHasNoRate() throws {
        var book = try Book(purpose: .envelope)
        book.records.targets.append(
            try FundingTarget(
                metadata: RecordMetadata(spaceID: book.basis.spaceID, createdAt: Date(timeIntervalSince1970: 0)),
                name: "Second", definition: FundingDefinition(purpose: .envelope)))
        let run = try fundingRun(basis: book.basis, records: book.records)
        let first = try book.request("50")
        let second = try book.request("250", second: true)
        let plan = try FundingEngine.propose(run: run, requests: [first, second], currentReadBasis: book.basis)
        let firstProposal = try #require(plan.proposals.first { $0.request == first })
        let secondProposal = try #require(plan.proposals.first { $0.request == second })
        #expect(firstProposal.suggested == (try Money("50", currency: .eur)))
        #expect(secondProposal.suggested == (try Money("0", currency: .eur)))
        #expect(secondProposal.shortage == (try Money("100", currency: .eur)))
    }

    @Test func aProposalStillNeedsTheRateOfItsOwnCurrencyAndNoDebtWithoutARate() throws {
        var book = try Book(purpose: .envelope)
        let run = try fundingRun(basis: book.basis, records: book.records)
        #expect(throws: DomainValidationError.invalidState("incomplete funding backing")) {
            try FundingEngine.propose(run: run, requests: [book.request("10", .usd)], currentReadBasis: book.basis)
        }
        let dollars = try #require(book.records.units.last)
        book.records.balances[ScopedReference(spaceID: book.basis.spaceID, id: dollars.id)] = .anchored(
            try Money("-300", currency: .usd))
        let owing = try fundingRun(basis: book.basis, records: book.records)
        #expect(throws: DomainValidationError.invalidState("incomplete funding backing")) {
            try FundingEngine.propose(run: owing, requests: [book.request("50")], currentReadBasis: book.basis)
        }
    }

    private struct Book {
        let basis: CalculationReadBasis
        var records: FundingRecords

        init(purpose: FundingPurpose) throws {
            basis = try executionBasis()
            records = try fundedRecords(basis: basis, cash: "500", assigned: "300")
            let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
            let target = try #require(records.targets.first)
            records.targets = [
                try FundingTarget(
                    id: target.id, metadata: target.metadata, name: target.name,
                    definition: FundingDefinition(purpose: purpose))
            ]
            let dollars = try Account(metadata: metadata, name: "Dollars", type: .bank)
            let unit = try AccountUnit(
                metadata: metadata, account: ScopedReference(spaceID: basis.spaceID, id: dollars.id), currency: .usd)
            records.accounts.append(dollars)
            records.units.append(unit)
            records.balances[ScopedReference(spaceID: basis.spaceID, id: unit.id)] = .anchored(
                try Money("1000", currency: .usd))
        }

        func request(_ amount: String, _ currency: Currency = .eur, second: Bool = false) throws -> FundingRequest {
            let target = try #require(second ? records.targets.last : records.targets.first)
            return try FundingRequest(
                target: ScopedReference(spaceID: basis.spaceID, id: target.id),
                money: Money(amount, currency: currency), order: second ? 1 : 0)
        }

        func setAside(_ amount: String, _ currency: Currency) throws -> FundingMutation {
            let target = try #require(records.targets.first)
            var mutation = FundingMutation()
            mutation.allocations = [
                try FundingAllocation(
                    metadata: RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0)),
                    target: ScopedReference(spaceID: basis.spaceID, id: target.id),
                    assignment: FundingAssignment(money: Money(amount, currency: currency)))
            ]
            return mutation
        }
    }
}
