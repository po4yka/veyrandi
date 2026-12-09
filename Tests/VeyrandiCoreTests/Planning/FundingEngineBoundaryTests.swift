import Foundation
import Testing
import VeyrandiCore

struct FundingEngineBoundaryTests {
    @Test func confirmedReleaseDoesNotRequireUnknownOpeningCash() throws {
        let basis = try executionBasis()
        var records = try fundedRecords(basis: basis)
        records.balances = [:]
        let allocation = try #require(records.allocations.first)
        let run = try fundingRun(basis: basis, records: records)
        var mutation = FundingMutation()
        let use = try FundingUse(
            metadata: RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0)),
            allocation: ScopedReference(spaceID: basis.spaceID, id: allocation.id), money: Money("20", currency: .eur),
            kind: .released(confirmedProtectedRelease: true))
        mutation.uses = [use]
        let accepted = try FundingEngine.accept(run: run, mutation: mutation, currentReadBasis: basis)
        let next = try FundingEngine.evaluate(read: accepted, currentReadBasis: accepted.basis)
        #expect(!next.isComplete)
        #expect(next.assigned == (try Money("280", currency: .eur)))
        #expect(next.gaps == run.gaps)
    }
    @Test func periodScopedAllocationStillReservesBackingInTheFundingRun() throws {
        let basis = try executionBasis()
        var records = try fundedRecords(basis: basis, cash: "500", assigned: "300")
        let original = try #require(records.allocations.first)
        let scoped = try FundingAllocation(
            id: original.id, metadata: original.metadata, target: original.target,
            assignment: original.assignment,
            period: FinancialDateRange(start: executionDay(20), end: executionDay(27)))
        records.allocations = [scoped]
        let run = try fundingRun(basis: basis, records: records)
        #expect(run.assigned == (try Money("300", currency: .eur)))
        #expect(run.unassigned == (try Money("200", currency: .eur)))
    }
    @Test func protectedReserveTargetDerivesProtectionAndRejectsUnprotectedAllocation() throws {
        let basis = try executionBasis()
        var records = try fundedRecords(basis: basis, cash: "500", assigned: "300")
        let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        let reserve = try FundingTarget(
            metadata: metadata, name: "Emergency",
            definition: FundingDefinition(purpose: .protectedReserve, target: Money("600", currency: .eur)))
        records.targets.append(reserve)
        let reference = ScopedReference(spaceID: basis.spaceID, id: reserve.id)
        let run = try fundingRun(basis: basis, records: records)

        let plan = try FundingEngine.propose(
            run: run, requests: [FundingRequest(target: reference, money: Money("100", currency: .eur))],
            currentReadBasis: basis)
        #expect(try #require(plan.proposals.first?.assignment).protected)

        var unprotected = FundingMutation()
        let loose = try FundingAssignment(money: Money("50", currency: .eur))
        unprotected.allocations = [try FundingAllocation(metadata: metadata, target: reference, assignment: loose)]
        #expect(throws: DomainValidationError.invalidState("protected reserve allocation must be protected")) {
            try FundingEngine.accept(run: run, mutation: unprotected, currentReadBasis: basis)
        }

        var protectedMutation = FundingMutation()
        let guarded = try FundingAssignment(money: Money("50", currency: .eur), protected: true)
        protectedMutation.allocations = [
            try FundingAllocation(metadata: metadata, target: reference, assignment: guarded)
        ]
        _ = try FundingEngine.accept(run: run, mutation: protectedMutation, currentReadBasis: basis)
    }

    @Test func independentSourceShortagesAreSummedOnce() throws {
        let basis = try executionBasis()
        var records = try fundedRecords(basis: basis, cash: "30", assigned: "50")
        let original = try #require(records.allocations.first)
        let first = try #require(records.units.first)
        let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        let firstAllocation = try FundingAllocation(
            id: original.id, metadata: metadata, target: original.target,
            assignment: FundingAssignment(
                money: original.assignment.money,
                source: .accountUnit(ScopedReference(spaceID: basis.spaceID, id: first.id))))
        records.allocations = [firstAllocation]
        for cash in ["30", "100"] {
            let account = try Account(metadata: metadata, name: "Additional " + cash, type: .cash)
            let unit = try AccountUnit(
                metadata: metadata, account: ScopedReference(spaceID: basis.spaceID, id: account.id), currency: .eur)
            let reference = ScopedReference(spaceID: basis.spaceID, id: unit.id)
            records.accounts.append(account)
            records.units.append(unit)
            records.balances[reference] = .anchored(try Money(cash, currency: .eur))
            if cash == "30" {
                let allocation = try FundingAllocation(
                    metadata: metadata, target: original.target,
                    assignment: FundingAssignment(money: Money("50", currency: .eur), source: .accountUnit(reference)))
                records.allocations.append(allocation)
            }
        }
        let run = try fundingRun(basis: basis, records: records)
        #expect(run.shortage == (try Money("40", currency: .eur)))
    }
    @Test func releaseCanReduceAnExistingShortageWithoutInventingBacking() throws {
        let basis = try executionBasis()
        let records = try fundedRecords(basis: basis, cash: "70", assigned: "100")
        let allocation = try #require(records.allocations.first)
        let run = try fundingRun(basis: basis, records: records)
        var mutation = FundingMutation()
        let use = try FundingUse(
            metadata: RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0)),
            allocation: ScopedReference(spaceID: basis.spaceID, id: allocation.id), money: Money("20", currency: .eur),
            kind: .released(confirmedProtectedRelease: true))
        mutation.uses = [use]
        let accepted = try FundingEngine.accept(run: run, mutation: mutation, currentReadBasis: basis)
        let next = try FundingEngine.evaluate(read: accepted, currentReadBasis: accepted.basis)
        #expect(next.shortage == (try Money("10", currency: .eur)))
        #expect(next.assigned == (try Money("80", currency: .eur)))
    }
    @Test func subminorReportingShortageCannotAcceptPhantomBacking() throws {
        let basis = try executionBasis()
        var records = try fundedRecords(basis: basis, cash: "0.01", assigned: "0.01")
        let target = try #require(records.targets.first)
        let rate = try ExchangeRateBasis(
            pair: CurrencyPair(source: .eur, destination: .usd), rate: ExactDecimal("0.1"),
            provenance: RateProvenance(source: "Synthetic", date: executionDay()))
        records.rates = [rate]
        let read = try FundingRead(basis: basis, cutoff: executionDay(), reportingCurrency: .usd, records: records)
        let run = try FundingEngine.evaluate(read: read, currentReadBasis: basis)
        var mutation = FundingMutation()
        let allocation = try FundingAllocation(
            metadata: RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0)),
            target: ScopedReference(spaceID: basis.spaceID, id: target.id),
            assignment: FundingAssignment(money: Money("0.01", currency: .eur)))
        mutation.allocations = [allocation]
        #expect(throws: DomainValidationError.self) {
            try FundingEngine.accept(run: run, mutation: mutation, currentReadBasis: basis)
        }
    }
    @Test func shortageAcceptancePreservesPreviousRead() throws {
        let basis = try executionBasis()
        let records = try fundedRecords(basis: basis)
        let target = try #require(records.targets.first)
        let run = try fundingRun(basis: basis, records: records)
        var mutation = FundingMutation()
        let allocation = try FundingAllocation(
            metadata: RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0)),
            target: ScopedReference(spaceID: basis.spaceID, id: target.id),
            assignment: FundingAssignment(money: Money("250", currency: .eur)))
        mutation.allocations = [allocation]
        #expect(throws: DomainValidationError.self) {
            try FundingEngine.accept(run: run, mutation: mutation, currentReadBasis: basis)
        }
        #expect(run.read.records.allocations == records.allocations)
    }

    @Test func unknownBalanceBlocksProposal() throws {
        let basis = try executionBasis()
        var records = try fundedRecords(basis: basis)
        records.balances = [:]
        let target = try #require(records.targets.first)
        let run = try fundingRun(basis: basis, records: records)
        #expect(!run.isComplete)
        let request = try FundingRequest(
            target: ScopedReference(spaceID: basis.spaceID, id: target.id), money: Money("1", currency: .eur))
        #expect(throws: DomainValidationError.self) {
            try FundingEngine.propose(run: run, requests: [request], currentReadBasis: basis)
        }
    }

    @Test func creditAndInvestmentCannotEnableLiquidFundingAndDepositOverrideSupplies() throws {
        let basis = try executionBasis()
        let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        for type in [AccountType.credit, .investment] {
            #expect(throws: DomainValidationError.invalidValue("account liquid funding")) {
                try Account(
                    metadata: metadata, name: type.rawValue, type: type,
                    inclusion: AccountInclusionPolicy(liquidFunding: true))
            }
        }
        var records = FundingRecords()
        let deposit = try Account(
            metadata: metadata, name: "deposit", type: .deposit,
            inclusion: AccountInclusionPolicy(liquidFunding: true))
        let unit = try AccountUnit(
            metadata: metadata, account: ScopedReference(spaceID: basis.spaceID, id: deposit.id), currency: .eur)
        records.accounts.append(deposit)
        records.units.append(unit)
        records.balances[ScopedReference(spaceID: basis.spaceID, id: unit.id)] = .anchored(
            try Money("100", currency: .eur))
        let run = try fundingRun(basis: basis, records: records)
        #expect(run.available == (try Money("100", currency: .eur)))
        #expect(run.excludedUnits.isEmpty)
    }

    @Test func archivedAccountsAndUnitsDoNotSupplyCash() throws {
        let basis = try executionBasis()
        let active = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        let archived = try RecordMetadata(
            spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0), state: .archived)
        var records = FundingRecords()
        var references: [String: ScopedReference<AccountUnit>] = [:]
        for (name, accountMetadata, unitMetadata) in [
            ("active", active, active), ("archivedAccount", archived, active), ("archivedUnit", active, archived),
        ] {
            let account = try Account(metadata: accountMetadata, name: name, type: .bank)
            let unit = try AccountUnit(
                metadata: unitMetadata, account: ScopedReference(spaceID: basis.spaceID, id: account.id),
                currency: .eur)
            records.accounts.append(account)
            records.units.append(unit)
            references[name] = ScopedReference(spaceID: basis.spaceID, id: unit.id)
            records.balances[ScopedReference(spaceID: basis.spaceID, id: unit.id)] = .anchored(
                try Money("100", currency: .eur))
        }
        let run = try fundingRun(basis: basis, records: records)
        #expect(run.available == (try Money("100", currency: .eur)))
        #expect(
            Set(run.excludedUnits) == [
                try #require(references["archivedAccount"]), try #require(references["archivedUnit"]),
            ])
    }

    @Test func negativeNetHasZeroAvailabilityAndSeparateDeficit() throws {
        let basis = try executionBasis()
        let records = try fundedRecords(basis: basis, cash: "-30", assigned: "10")
        let run = try fundingRun(basis: basis, records: records)
        #expect(run.available.isZero)
        #expect(run.deficit == (try Money("30", currency: .eur)))
        #expect(run.shortage == (try Money("10", currency: .eur)))
    }

    @Test func sourceAndPooledAssignmentsShareBacking() throws {
        let basis = try executionBasis()
        var records = try fundedRecords(basis: basis, cash: "100", assigned: "60")
        let target = try #require(records.targets.first)
        let unit = try #require(records.units.first)
        let allocation = try FundingAllocation(
            metadata: RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0)),
            target: ScopedReference(spaceID: basis.spaceID, id: target.id),
            assignment: FundingAssignment(
                money: Money("50", currency: .eur),
                source: .accountUnit(ScopedReference(spaceID: basis.spaceID, id: unit.id))))
        records.allocations.append(allocation)
        let run = try fundingRun(basis: basis, records: records)
        #expect(run.assigned == (try Money("110", currency: .eur)))
        #expect(run.shortage == (try Money("10", currency: .eur)))
    }

    @Test func sourceShortageCannotBorrowAnotherUnitsBacking() throws {
        let basis = try executionBasis()
        var records = try fundedRecords(basis: basis, cash: "30", assigned: "20")
        let target = try #require(records.targets.first)
        let first = try #require(records.units.first)
        let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        let secondAccount = try Account(metadata: metadata, name: "Other", type: .cash)
        let second = try AccountUnit(
            metadata: metadata, account: ScopedReference(spaceID: basis.spaceID, id: secondAccount.id), currency: .eur)
        records.accounts.append(secondAccount)
        records.units.append(second)
        records.balances[ScopedReference(spaceID: basis.spaceID, id: second.id)] = .anchored(
            try Money("70", currency: .eur))
        let allocation = try FundingAllocation(
            metadata: metadata, target: ScopedReference(spaceID: basis.spaceID, id: target.id),
            assignment: FundingAssignment(
                money: Money("50", currency: .eur),
                source: .accountUnit(ScopedReference(spaceID: basis.spaceID, id: first.id))))
        records.allocations.append(allocation)
        let run = try fundingRun(basis: basis, records: records)
        #expect(run.unassigned == (try Money("30", currency: .eur)))
        #expect(run.shortage == (try Money("20", currency: .eur)))
    }

    @Test func staleReadAndDuplicateAllocationAreRejected() throws {
        let basis = try executionBasis()
        var records = try fundedRecords(basis: basis)
        let run = try fundingRun(basis: basis, records: records)
        #expect(throws: DomainValidationError.self) { try run.requireCurrent(executionBasis(spaceID: basis.spaceID)) }
        let allocation = try #require(records.allocations.first)
        records.allocations.append(allocation)
        #expect(throws: DomainValidationError.self) { try fundingRun(basis: basis, records: records) }
    }
}

extension FundingEngineBoundaryTests {
    @Test func inverseOnlyRateConvertsEveryFundingPath() throws {
        let basis = try executionBasis()
        let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        let records = try usdBackedRecords(basis: basis, rates: [eurToUsd("1.2")])
        let run = try fundingRun(basis: basis, records: records)
        #expect(run.isComplete)
        #expect(run.available == (try Money("100", currency: .eur)))

        let target = try #require(records.targets.first)
        let reference = ScopedReference(spaceID: basis.spaceID, id: target.id)
        let plan = try FundingEngine.propose(
            run: run, requests: [FundingRequest(target: reference, money: Money("60", currency: .usd))],
            currentReadBasis: basis)
        #expect(try #require(plan.proposals.first).suggested == (try Money("60", currency: .usd)))

        var mutation = FundingMutation()
        let dollarAllocation = try FundingAllocation(
            metadata: metadata, target: reference, assignment: FundingAssignment(money: Money("60", currency: .usd)))
        mutation.allocations = [dollarAllocation]
        let accepted = try FundingEngine.accept(run: run, mutation: mutation, currentReadBasis: basis)
        let next = try FundingEngine.evaluate(read: accepted, currentReadBasis: accepted.basis)
        #expect(next.assigned == (try Money("50", currency: .eur)))
        #expect(next.isComplete)

        let goal = try SavingsGoal(metadata: metadata, target: reference)
        let context = try FinancialCalculationContext(
            basis: accepted.basis, cutoff: executionDay(), reportingCurrency: .eur, rates: records.rates)
        let progress = try GoalProgress.evaluate(
            goal: goal, target: target, funding: next, context: context, current: accepted.basis)
        #expect(progress.gaps.isEmpty)
        #expect(
            progress.value?.funded == ExactQuantity(value: ExactRational(try ExactDecimal("60")), unit: .money(.usd)))
    }

    @Test func directRateWinsOverNonReciprocalSameDayInverseAtEvaluation() throws {
        let basis = try executionBasis()
        let direct = try ExchangeRateBasis(
            pair: CurrencyPair(source: .usd, destination: .eur), rate: ExactDecimal("0.9"),
            provenance: RateProvenance(source: "Synthetic", date: executionDay()))
        let records = try usdBackedRecords(basis: basis, rates: [direct, eurToUsd("1.2")])
        let run = try fundingRun(basis: basis, records: records)
        #expect(run.available == (try Money("108", currency: .eur)))
    }

    @Test func fundingReadRejectsASecondRateForOneOrderedPair() throws {
        let basis = try executionBasis()
        let records = try usdBackedRecords(basis: basis, rates: [usdToEur("0.9"), usdToEur("0.95")])
        #expect(throws: DomainValidationError.duplicateIdentity) { try fundingRun(basis: basis, records: records) }
    }

    @Test func zeroBalanceWithoutRateDoesNotBlockTheRun() throws {
        let basis = try executionBasis()
        let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        var records = try fundedRecords(basis: basis)
        let account = try Account(metadata: metadata, name: "Empty dollars", type: .cash)
        let unit = try AccountUnit(
            metadata: metadata, account: ScopedReference(spaceID: basis.spaceID, id: account.id), currency: .usd)
        records.accounts.append(account)
        records.units.append(unit)
        records.balances[ScopedReference(spaceID: basis.spaceID, id: unit.id)] = .anchored(
            try Money("0", currency: .usd))
        let run = try fundingRun(basis: basis, records: records)
        #expect(run.isComplete)
        #expect(run.available == (try Money("500", currency: .eur)))
        #expect(run.backing.count == 2)

        records.balances[ScopedReference(spaceID: basis.spaceID, id: unit.id)] = .anchored(
            try Money("1", currency: .usd))
        let rated = try fundingRun(basis: basis, records: records)
        #expect(rated.gaps == [.conversion(CurrencyPair(source: .usd, destination: .eur))])
    }

    @Test func fullyUsedAllocationsLeaveNoGaps() throws {
        let basis = try executionBasis()
        let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        var records = try fundedRecords(basis: basis)
        let target = try #require(records.targets.first)
        let targetReference = ScopedReference(spaceID: basis.spaceID, id: target.id)

        let dollars = try FundingAllocation(
            metadata: metadata, target: targetReference,
            assignment: FundingAssignment(money: Money("40", currency: .usd)))
        let archived = try RecordMetadata(
            spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0), state: .archived)
        let account = try Account(metadata: archived, name: "Old bank", type: .bank)
        let unit = try AccountUnit(
            metadata: archived, account: ScopedReference(spaceID: basis.spaceID, id: account.id), currency: .eur)
        let source = ScopedReference(spaceID: basis.spaceID, id: unit.id)
        let sourced = try FundingAllocation(
            metadata: metadata, target: targetReference,
            assignment: FundingAssignment(money: Money("25", currency: .eur), source: .accountUnit(source)))
        records.accounts.append(account)
        records.units.append(unit)
        records.allocations.append(contentsOf: [dollars, sourced])
        for allocation in [dollars, sourced] {
            records.uses.append(
                try FundingUse(
                    metadata: metadata, allocation: ScopedReference(spaceID: basis.spaceID, id: allocation.id),
                    money: allocation.assignment.money, kind: .released(confirmedProtectedRelease: false)))
        }
        let run = try fundingRun(basis: basis, records: records)
        #expect(run.isComplete)
        #expect(run.outstanding[dollars.id]?.isZero == true)
        #expect(run.assigned == (try Money("300", currency: .eur)))
    }

    @Test func outstandingMoneyOnAnIneligibleSourceIsNotReportedAsMissingBalance() throws {
        let basis = try executionBasis()
        let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        var records = try fundedRecords(basis: basis)
        let target = try #require(records.targets.first)
        let targetReference = ScopedReference(spaceID: basis.spaceID, id: target.id)
        let archived = try RecordMetadata(
            spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0), state: .archived)
        let oldAccount = try Account(metadata: archived, name: "Old bank", type: .bank)
        let oldUnit = try AccountUnit(
            metadata: archived, account: ScopedReference(spaceID: basis.spaceID, id: oldAccount.id), currency: .eur)
        let newAccount = try Account(metadata: metadata, name: "New bank", type: .bank)
        let newUnit = try AccountUnit(
            metadata: metadata, account: ScopedReference(spaceID: basis.spaceID, id: newAccount.id), currency: .eur)
        let oldReference = ScopedReference(spaceID: basis.spaceID, id: oldUnit.id)
        let newReference = ScopedReference(spaceID: basis.spaceID, id: newUnit.id)
        records.accounts.append(contentsOf: [oldAccount, newAccount])
        records.units.append(contentsOf: [oldUnit, newUnit])
        for reference in [oldReference, newReference] {
            let sourced = try FundingAllocation(
                metadata: metadata, target: targetReference,
                assignment: FundingAssignment(money: Money("25", currency: .eur), source: .accountUnit(reference)))
            records.allocations.append(sourced)
        }
        let run = try fundingRun(basis: basis, records: records)
        #expect(run.gaps == [.ineligibleSource(oldReference), .balance(newReference)])
    }

    @Test func independentDisplaysKeepDocumentedRoundingAndExactValues() throws {
        let basis = try executionBasis()
        let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        var records = try fundedRecords(basis: basis, cash: "0.03", assigned: "0.01")
        let unit = try #require(records.units.first)
        let stored = try #require(records.allocations.first)
        records.units = [try AccountUnit(id: unit.id, metadata: unit.metadata, account: unit.account, currency: .usd)]
        records.balances[ScopedReference(spaceID: basis.spaceID, id: unit.id)] = .anchored(
            try Money("0.03", currency: .usd))
        let dollars = try FundingAllocation(
            id: stored.id, metadata: metadata, target: stored.target,
            assignment: FundingAssignment(money: Money("0.01", currency: .usd)))
        let halfRate = try ExchangeRateBasis(
            pair: CurrencyPair(source: .usd, destination: .eur), rate: ExactDecimal("0.5"),
            provenance: RateProvenance(source: "Synthetic", date: executionDay()))
        records.allocations = [dollars]
        records.rates = [halfRate]
        let run = try fundingRun(basis: basis, records: records)
        #expect(run.isComplete)
        #expect(run.netCash.value == ExactRational(try ExactDecimal("0.015")))
        #expect(run.available == (try Money("0.01", currency: .eur)))
        #expect(run.assigned == (try Money("0", currency: .eur)))
        #expect(run.unassigned == (try Money("0.01", currency: .eur)))
        #expect(run.shortage.isZero)
        #expect(run.exactShortage.value.isZero)
    }

    @Test func displayedUnassignedMoneyIsAcceptedAndOneMinorUnitMoreIsNot() throws {
        let basis = try executionBasis()
        var records = try fundedRecords(basis: basis, cash: "20.02", assigned: "10")
        let unit = try #require(records.units.first)
        let target = try #require(records.targets.first)
        records.units = [try AccountUnit(id: unit.id, metadata: unit.metadata, account: unit.account, currency: .usd)]
        records.balances[ScopedReference(spaceID: basis.spaceID, id: unit.id)] = .anchored(
            try Money("20.02", currency: .usd))
        records.allocations = []
        let usdToEur = try ExchangeRateBasis(
            pair: CurrencyPair(source: .usd, destination: .eur), rate: ExactDecimal("0.4998"),
            provenance: RateProvenance(source: "Synthetic", date: executionDay()))
        records.rates = [usdToEur]
        let run = try fundingRun(basis: basis, records: records)
        #expect(run.unassigned == (try Money("10.00", currency: .eur)))
        let reference = ScopedReference(spaceID: basis.spaceID, id: target.id)
        let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))

        var shown = FundingMutation()
        let shownAllocation = try FundingAllocation(
            metadata: metadata, target: reference,
            assignment: FundingAssignment(money: Money("10.00", currency: .eur)))
        shown.allocations = [shownAllocation]
        _ = try FundingEngine.accept(run: run, mutation: shown, currentReadBasis: basis)

        var above = FundingMutation()
        let aboveAllocation = try FundingAllocation(
            metadata: metadata, target: reference,
            assignment: FundingAssignment(money: Money("10.01", currency: .eur)))
        above.allocations = [aboveAllocation]
        #expect(throws: DomainValidationError.self) {
            try FundingEngine.accept(run: run, mutation: above, currentReadBasis: basis)
        }
    }

    @Test func effectiveRecordsCannotHangUnderTrashedParents() throws {
        let basis = try executionBasis()
        let trashed = try RecordMetadata.fixture(
            spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0),
            state: .trashed(removedAt: Date(timeIntervalSince1970: 10)))
        var records = try fundedRecords(basis: basis)
        let target = try #require(records.targets.first)
        let stored = try #require(records.allocations.first)

        var trashedTarget = records
        let removedTarget = try FundingTarget(
            id: target.id, metadata: trashed, name: target.name, definition: target.definition)
        trashedTarget.targets = [removedTarget]
        #expect(throws: DomainValidationError.invalidState("effective allocation under a trashed target")) {
            try fundingRun(basis: basis, records: trashedTarget)
        }

        let removedAllocation = try FundingAllocation(
            id: stored.id, metadata: trashed, target: stored.target, assignment: stored.assignment)
        records.allocations = [removedAllocation]
        let releaseUse = try FundingUse(
            metadata: RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0)),
            allocation: ScopedReference(spaceID: basis.spaceID, id: stored.id), money: Money("20", currency: .eur),
            kind: .released(confirmedProtectedRelease: true))
        records.uses = [releaseUse]
        #expect(throws: DomainValidationError.invalidState("effective use of a trashed allocation")) {
            try fundingRun(basis: basis, records: records)
        }

        records.targets = trashedTarget.targets
        records.uses = []
        _ = try fundingRun(basis: basis, records: records)
    }

    private func usdToEur(_ value: String) throws -> ExchangeRateBasis {
        try ExchangeRateBasis(
            pair: CurrencyPair(source: .usd, destination: .eur), rate: ExactDecimal(value),
            provenance: RateProvenance(source: "Synthetic", date: executionDay()))
    }

    private func eurToUsd(_ value: String) throws -> ExchangeRateBasis {
        try ExchangeRateBasis(
            pair: CurrencyPair(source: .eur, destination: .usd), rate: ExactDecimal(value),
            provenance: RateProvenance(source: "Synthetic", date: executionDay()))
    }

    private func usdBackedRecords(basis: CalculationReadBasis, rates: [ExchangeRateBasis]) throws -> FundingRecords {
        let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        let account = try Account(metadata: metadata, name: "Dollars", type: .bank)
        let unit = try AccountUnit(
            metadata: metadata, account: ScopedReference(spaceID: basis.spaceID, id: account.id), currency: .usd)
        var records = FundingRecords()
        records.accounts = [account]
        records.units = [unit]
        records.balances[ScopedReference(spaceID: basis.spaceID, id: unit.id)] = .anchored(
            try Money("120", currency: .usd))
        let dollarTarget = try FundingTarget(
            metadata: metadata, name: "Trip",
            definition: FundingDefinition(purpose: .plan, target: Money("600", currency: .usd)))
        records.targets = [dollarTarget]
        records.rates = rates
        return records
    }
}

func fundingRun(basis: CalculationReadBasis, records: FundingRecords) throws -> FundingRun {
    let read = try FundingRead(basis: basis, cutoff: executionDay(), reportingCurrency: .eur, records: records)
    return try FundingEngine.evaluate(read: read, currentReadBasis: basis)
}
