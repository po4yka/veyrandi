import Testing
import VeyrandiCore

struct FinancialEngineReadContractTests {
    private struct Supplied {
        let account: Account
        let unit: AccountUnit
        let event: LedgerEvent
    }

    private func supplied(_ fixture: FinancialEngineFixture) throws -> Supplied {
        let account = try Account(metadata: fixture.metadata, name: "Supplied", type: .cash)
        let unit = try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: fixture.metadata.spaceID, id: account.id),
            currency: .usd)
        return Supplied(account: account, unit: unit, event: try fixture.expense("5"))
    }

    @Test func aFundingReadReplacesLedgerOwnedCollectionsAndKeepsCallerOwnedOnes() throws {
        let fixture = try FinancialEngineFixture()
        let ledgerEvent = try fixture.expense("300")
        let ledger = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit],
            openings: [fixture.opening], events: [ledgerEvent])
        let read = try fixture.read(ledger: ledger)
        let extra = try supplied(fixture)
        let target = try FundingTarget(
            metadata: fixture.metadata, name: "Trip",
            definition: FundingDefinition(
                purpose: .goal, target: Money("100", currency: .usd), policy: .amountByDate(fixture.day)))
        let allocation = try FundingAllocation(
            metadata: fixture.metadata, target: .init(spaceID: fixture.metadata.spaceID, id: target.id),
            assignment: FundingAssignment(money: Money("10", currency: .usd)))
        var records = FundingRecords()
        records.accounts = [extra.account]
        records.units = [extra.unit]
        records.events = [extra.event]
        records.balances[fixture.reference] = .anchored(try Money("999", currency: .usd))
        records.targets = [target]
        records.allocations = [allocation]
        let funding = try read.fundingRead(cutoff: fixture.day, reportingCurrency: .usd, records: records)
        #expect(funding.records.accounts == ledger.accounts)
        #expect(funding.records.units == ledger.units)
        #expect(funding.records.events == ledger.events)
        #expect(funding.records.balances[fixture.reference] == .anchored(try Money("700", currency: .usd)))
        #expect(funding.records.targets == [target])
        #expect(funding.records.allocations == [allocation])
    }

    @Test func aForecastReadReplacesLedgerOwnedCollectionsAndKeepsCallerOwnedOnes() throws {
        let fixture = try FinancialEngineFixture()
        let tomorrow = try fixture.day.adding(days: 1)
        let ledgerEvent = try fixture.expense("300", on: tomorrow)
        let ledger = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit],
            openings: [fixture.opening], events: [ledgerEvent])
        let read = try fixture.read(ledger: ledger)
        let extra = try supplied(fixture)
        let obligation = try Obligation(
            metadata: fixture.metadata,
            terms: ObligationTerms(direction: .payable, due: Money("900", currency: .usd), dueDate: tomorrow))
        let assumption = try ForecastAssumption(
            metadata: fixture.metadata, money: Money("-50", currency: .usd), date: tomorrow)
        let rate = try ExchangeRateBasis(
            pair: CurrencyPair(source: .usd, destination: .eur), rate: ExactDecimal("0.9"),
            provenance: RateProvenance(source: "ECB", date: fixture.day))
        var records = ForecastRecords()
        records.accounts = [extra.account]
        records.units = [extra.unit]
        records.events = [extra.event]
        records.startingBalances[fixture.reference] = .anchored(try Money("999", currency: .usd))
        records.obligations = [obligation]
        records.assumptions = [assumption]
        records.rates = [rate]
        let forecast = try read.forecastRead(
            cutoff: fixture.day, horizon: FinancialDateRange(start: tomorrow, end: tomorrow),
            reportingCurrency: .usd, records: records)
        #expect(forecast.records.accounts == ledger.accounts)
        #expect(forecast.records.units == ledger.units)
        #expect(forecast.records.events == ledger.events)
        #expect(forecast.records.startingBalances[fixture.reference] == .anchored(try Money("1000", currency: .usd)))
        #expect(forecast.records.obligations == [obligation])
        #expect(forecast.records.assumptions == [assumption])
        #expect(forecast.records.rates == [rate])
    }

    private func result(
        generation: Revision, gaps: [String] = []
    ) throws -> (FinancialCalculationResult<ExactQuantity>, FinancialEngineFixture) {
        let fixture = try FinancialEngineFixture()
        let basis = try CalculationReadBasis(
            spaceID: fixture.basis.spaceID, principal: fixture.basis.principal, storeID: fixture.basis.storeID,
            storeGeneration: generation, accessRevision: fixture.basis.accessRevision)
        let context = try FinancialCalculationContext(basis: basis, cutoff: fixture.day, reportingCurrency: .usd)
        let value = ExactQuantity(value: .one, unit: .money(.usd))
        return (
            try FinancialCalculationResult(context: context, formula: "Projection", value: value, gaps: gaps), fixture
        )
    }

    private func basis(_ fixture: FinancialEngineFixture, generation: Revision) throws -> CalculationReadBasis {
        try CalculationReadBasis(
            spaceID: fixture.basis.spaceID, principal: fixture.basis.principal, storeID: fixture.basis.storeID,
            storeGeneration: generation, accessRevision: fixture.basis.accessRevision)
    }

    @Test func aStaleResultCannotBeProjectedIntoAnInputField() throws {
        let (stale, fixture) = try result(generation: Revision(5))
        let current = try basis(fixture, generation: Revision(7))
        #expect(throws: DomainValidationError.conflict) {
            try stale.inputValue(name: "amount", currentReadBasis: current)
        }
    }

    @Test func aCurrentCompleteResultProjectsToTheSameExactValue() throws {
        let (current, fixture) = try result(generation: Revision(5))
        let projected = try current.inputValue(
            name: "amount", currentReadBasis: basis(fixture, generation: Revision(5)))
        #expect(projected == .exact(name: "amount", value: ExactQuantity(value: .one, unit: .money(.usd))))
    }

    @Test func aCurrentPartialResultStillProjectsToAMissingField() throws {
        let (partial, fixture) = try result(generation: Revision(5), gaps: ["Unknown cost"])
        let projected = try partial.inputValue(
            name: "amount", currentReadBasis: basis(fixture, generation: Revision(5)))
        #expect(projected == .missing(name: "amount", reason: "Unknown cost"))
    }

    // MARK: Planning validation cost and coverage direction (F228, F236)

    private struct PlanningFixture {
        let fixture: FinancialEngineFixture
        let read: FinancialEngineRead
        let events: [LedgerEvent]
        let obligations: [Obligation]
        let coverage: [PaidCoverage]
    }

    private func reference<T: DomainEntity>(
        _ fixture: FinancialEngineFixture, _ id: EntityID<T>
    ) -> ScopedReference<T> {
        .init(spaceID: fixture.metadata.spaceID, id: id)
    }

    private func largePlanning(
        obligationCount: Int, eventCount: Int, coverageCount: Int
    ) throws -> PlanningFixture {
        let fixture = try FinancialEngineFixture()
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit, amount: Money("1000000", currency: .usd), date: fixture.day)
        let events = try (0..<eventCount).map { _ in try fixture.expense("2") }
        let ledger = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit],
            openings: [opening], events: events)
        let obligations = try (0..<obligationCount).map { _ in
            try Obligation(
                metadata: fixture.metadata,
                terms: ObligationTerms(direction: .payable, due: Money("100", currency: .usd), dueDate: fixture.day))
        }
        let coverage = try (0..<coverageCount).map { index in
            let component = try #require(events[index].components.first)
            return try PaidCoverage(
                metadata: fixture.metadata, obligation: reference(fixture, obligations[index % obligationCount].id),
                actualComponent: reference(fixture, component.id),
                amounts: CoverageAmounts(
                    obligationMoney: Money("1", currency: .usd), actualMoney: Money("1", currency: .usd)))
        }
        return PlanningFixture(
            fixture: fixture, read: try fixture.read(ledger: ledger), events: events, obligations: obligations,
            coverage: coverage)
    }

    @Test(.timeLimit(.minutes(1)))
    func planningValidationOfAMidSizeLedgerMatchesDirectCalendarStatus() throws {
        let planning = try largePlanning(obligationCount: 300, eventCount: 2000, coverageCount: 1000)
        let fixture = planning.fixture
        var records = FinancialPlanningRecords()
        records.obligations = planning.obligations
        records.coverage = planning.coverage
        let evaluation = try planning.read.validatePlanning(
            read: FinancialPlanningRead(basis: planning.read.basis, records: records), cutoff: fixture.day,
            reportingCurrency: .usd, currentReadBasis: planning.read.basis)
        #expect(evaluation.calendar.count == 300)
        let available = Dictionary(
            uniqueKeysWithValues: planning.events.flatMap(\.components).map {
                (reference(fixture, $0.id), $0.amount)
            })
        let dates = Dictionary(
            uniqueKeysWithValues: planning.events.flatMap { event in
                event.components.map { (reference(fixture, $0.id), event.dates.financialDate) }
            })
        for obligation in planning.obligations.prefix(30) {
            let direct = try ObligationCalendar.status(
                obligation: obligation, coverage: planning.coverage,
                actuals: CalendarActuals(available: available, dates: dates), asOf: fixture.day)
            let item = try #require(evaluation.calendar.first { $0.obligation.id == obligation.id })
            #expect(item == direct)
            #expect(item.paid.amount.isPositive)
        }
    }

    private func event(
        _ fixture: FinancialEngineFixture, purpose: ComponentPurpose, amount: String,
        movements: [(unit: AccountUnit, amount: String)]
    ) throws -> LedgerEvent {
        let component = try EventComponent(
            metadata: fixture.metadata, purpose: purpose, amount: Money(amount, currency: .usd))
        let moves = try movements.map {
            try AccountMovement(
                metadata: fixture.metadata, component: reference(fixture, component.id), unit: $0.unit,
                amount: Money($0.amount, currency: .usd))
        }
        return try LedgerEvent(
            metadata: fixture.metadata,
            dates: DateRoles(financialDate: fixture.day, recordedAt: fixture.metadata.createdAt),
            content: LedgerEventContent(components: [component], movements: moves))
    }

    private func validate(
        direction: ObligationDirection, event: LedgerEvent, fixture: FinancialEngineFixture,
        extra: (account: Account, unit: AccountUnit)? = nil
    ) throws -> FinancialPlanningEvaluation {
        let ledger = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account] + (extra.map { [$0.account] } ?? []),
            units: [fixture.unit] + (extra.map { [$0.unit] } ?? []),
            openings: [fixture.opening], events: [event])
        let read = try fixture.read(ledger: ledger)
        let money = try Money("10", currency: .usd)
        let obligation = try Obligation(
            metadata: fixture.metadata, terms: ObligationTerms(direction: direction, due: money, dueDate: fixture.day))
        let component = try #require(event.components.first)
        let coverage = try PaidCoverage(
            metadata: fixture.metadata, obligation: reference(fixture, obligation.id),
            actualComponent: reference(fixture, component.id),
            amounts: CoverageAmounts(obligationMoney: money, actualMoney: money))
        var records = FinancialPlanningRecords()
        records.obligations = [obligation]
        records.coverage = [coverage]
        return try read.validatePlanning(
            read: FinancialPlanningRead(basis: read.basis, records: records), cutoff: fixture.day,
            reportingCurrency: .usd, currentReadBasis: read.basis)
    }

    /// A balanced component between the fixture cash unit and a second account of the given type.
    private func balanced(
        _ fixture: FinancialEngineFixture, purpose: ComponentPurpose, counter: AccountType, cash: String
    ) throws -> (event: LedgerEvent, account: Account, unit: AccountUnit) {
        let account = try Account(metadata: fixture.metadata, name: "Counter", type: counter)
        let unit = try AccountUnit(
            metadata: fixture.metadata, account: reference(fixture, account.id), currency: .usd)
        let other = cash.hasPrefix("-") ? String(cash.dropFirst()) : "-" + cash
        let event = try event(
            fixture, purpose: purpose, amount: "40", movements: [(fixture.unit, cash), (unit, other)])
        return (event, account, unit)
    }

    private func covers(
        _ direction: ObligationDirection, _ shape: (event: LedgerEvent, account: Account, unit: AccountUnit),
        _ fixture: FinancialEngineFixture
    ) throws -> FinancialPlanningEvaluation {
        try validate(direction: direction, event: shape.event, fixture: fixture, extra: (shape.account, shape.unit))
    }

    @Test(arguments: [ComponentPurpose.debtPrincipal, .transferPrincipal])
    func aCardRepaymentCoversAPayableAndNeverAReceivable(purpose: ComponentPurpose) throws {
        let fixture = try FinancialEngineFixture()
        let repayment = try balanced(fixture, purpose: purpose, counter: .credit, cash: "-40")
        #expect(try covers(.payable, repayment, fixture).calendar.map(\.status) == [.paid])
        #expect(throws: DomainValidationError.invalidValue("coverage actual direction")) {
            try covers(.receivable, repayment, fixture)
        }
    }

    @Test func aBalancedReceiptWithACreditCounterSideCoversAReceivableAndNeverAPayable() throws {
        let fixture = try FinancialEngineFixture()
        let receipt = try balanced(fixture, purpose: .debtPrincipal, counter: .credit, cash: "40")
        #expect(try covers(.receivable, receipt, fixture).calendar.map(\.status) == [.paid])
        #expect(throws: DomainValidationError.invalidValue("coverage actual direction")) {
            try covers(.payable, receipt, fixture)
        }
    }

    @Test func aBalancedComponentWithoutACreditSideCannotBackPaidCoverage() throws {
        let fixture = try FinancialEngineFixture()
        let transfer = try balanced(fixture, purpose: .transferPrincipal, counter: .cash, cash: "-40")
        for direction in [ObligationDirection.payable, .receivable] {
            #expect(throws: DomainValidationError.invalidValue("coverage actual direction")) {
                try covers(direction, transfer, fixture)
            }
        }
    }

    @Test func anOutflowCoversAPayableAndAnInflowCoversAReceivable() throws {
        let fixture = try FinancialEngineFixture()
        let outflow = try validate(direction: .payable, event: try fixture.expense("10"), fixture: fixture)
        #expect(outflow.calendar.map(\.status) == [.paid])
        let income = try event(fixture, purpose: .income, amount: "10", movements: [(fixture.unit, "10")])
        let inflow = try validate(direction: .receivable, event: income, fixture: fixture)
        #expect(inflow.calendar.map(\.status) == [.paid])
    }

    @Test func aLedgerComponentIsNeverNegativeSoPlanningValidationNeedsNoObligation() throws {
        let fixture = try FinancialEngineFixture()
        #expect(throws: DomainValidationError.self) {
            try EventComponent(metadata: fixture.metadata, purpose: .expense, amount: Money("-1", currency: .usd))
        }
        let ledger = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit],
            openings: [fixture.opening], events: [try fixture.expense("10")])
        let read = try fixture.read(ledger: ledger)
        let evaluation = try read.validatePlanning(
            read: FinancialPlanningRead(basis: read.basis, records: FinancialPlanningRecords()),
            cutoff: fixture.day, reportingCurrency: .usd, currentReadBasis: read.basis)
        #expect(evaluation.calendar.isEmpty)
    }
}
