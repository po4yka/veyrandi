import Testing
import VeyrandiCore

struct ForecastTransferCoverageTests {
    @Test func ownAccountTransferCannotSettleAPayableObligation() throws {
        let fixture = try FinancialEngineFixture()
        let tomorrow = try fixture.day.adding(days: 1)
        let other = try Account(metadata: fixture.metadata, name: "Other cash", type: .cash)
        let destination = try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: fixture.metadata.spaceID, id: other.id), currency: .usd)
        let money = try Money("100", currency: .usd)
        let component = try EventComponent(metadata: fixture.metadata, purpose: .transferPrincipal, amount: money)
        let componentRef = ScopedReference<EventComponent>(spaceID: fixture.metadata.spaceID, id: component.id)
        let debit = try AccountMovement(
            metadata: fixture.metadata, component: componentRef, unit: fixture.unit, amount: money.negated())
        let credit = try AccountMovement(
            metadata: fixture.metadata, component: componentRef, unit: destination, amount: money)
        let event = try LedgerEvent(
            metadata: fixture.metadata, dates: DateRoles(financialDate: tomorrow),
            content: LedgerEventContent(components: [component], movements: [debit, credit]))
        let obligation = try Obligation(
            metadata: fixture.metadata, terms: ObligationTerms(direction: .payable, due: money, dueDate: tomorrow))
        let coverage = try PaidCoverage(
            metadata: fixture.metadata, obligation: .init(spaceID: fixture.metadata.spaceID, id: obligation.id),
            actualComponent: componentRef, amounts: CoverageAmounts(obligationMoney: money, actualMoney: money))
        var records = ForecastRecords()
        records.accounts = [fixture.account, other]
        records.units = [fixture.unit, destination]
        records.startingBalances[fixture.reference] = .anchored(try Money("1000", currency: .usd))
        records.startingBalances[.init(spaceID: fixture.metadata.spaceID, id: destination.id)] = .anchored(
            Money(.zero, currency: .usd))
        records.events = [event]
        records.obligations = [obligation]
        records.coverage = [coverage]
        let read = try ForecastRead(
            basis: fixture.basis, cutoff: fixture.day, horizon: FinancialDateRange(start: tomorrow, end: tomorrow),
            reportingCurrency: .usd, records: records)
        #expect(throws: DomainValidationError.invalidValue("coverage actual direction")) {
            try ForecastRun.evaluate(read: read, currentReadBasis: fixture.basis)
        }
    }

    @Test func aForecastReadHoldsTheAccountOfEveryUnit() throws {
        let fixture = try FinancialEngineFixture()
        var records = ForecastRecords()
        records.units = [fixture.unit]
        let read = { (records: ForecastRecords) in
            try ForecastRead(
                basis: fixture.basis, cutoff: fixture.day,
                horizon: FinancialDateRange(start: fixture.day, end: fixture.day), reportingCurrency: .usd,
                records: records)
        }
        #expect(throws: DomainValidationError.missingReference("forecast unit account")) { try read(records) }
        let foreign = try Account(metadata: RecordMetadata(spaceID: SpaceID()), name: "Foreign", type: .cash)
        records.accounts = [fixture.account, foreign]
        #expect(throws: DomainValidationError.scopeMismatch) { try read(records) }
        records.accounts = [fixture.account, fixture.account]
        #expect(throws: DomainValidationError.duplicateIdentity) { try read(records) }
        records.accounts = [fixture.account]
        #expect(try read(records).records.accounts == [fixture.account])
    }

    @Test func aForecastComponentBelongsToOneEvent() throws {
        let fixture = try FinancialEngineFixture()
        let event = try fixture.expense("10")
        let copy = try LedgerEvent(
            metadata: fixture.metadata, dates: event.dates,
            content: LedgerEventContent(components: event.components, movements: event.movements))
        var records = ForecastRecords()
        records.events = [event, copy]
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try ForecastRead(
                basis: fixture.basis, cutoff: fixture.day,
                horizon: FinancialDateRange(start: fixture.day, end: fixture.day), reportingCurrency: .usd,
                records: records)
        }
    }
}

extension ForecastTransferCoverageTests {
    /// One coverage component on the fixture bank unit and an optional counter account, and the expected verdict.
    struct CoverageShape: Sendable, CustomTestStringConvertible {
        let purpose: ComponentPurpose
        let amount: String
        let bank: String
        let counter: AccountType?
        let counterAmount: String
        let direction: ObligationDirection
        let accepted: Bool

        var testDescription: String {
            let side = counter.map { "\($0) \(counterAmount)" } ?? "no counter"
            return "\(purpose) \(amount): bank \(bank), \(side), for \(direction)"
        }

        /// The shape for both directions; it covers only the given direction, or none for nil.
        static func both(
            _ purpose: ComponentPurpose, amount: String = "40", bank: String, counter: AccountType? = nil,
            counterAmount: String = "0", covers: ObligationDirection?
        ) -> [Self] {
            [ObligationDirection.payable, .receivable].map {
                .init(
                    purpose: purpose, amount: amount, bank: bank, counter: counter, counterAmount: counterAmount,
                    direction: $0, accepted: $0 == covers)
            }
        }

        static let all: [Self] = [
            both(.debtPrincipal, bank: "-40", counter: .credit, counterAmount: "40", covers: .payable),
            both(.transferPrincipal, bank: "-40", counter: .credit, counterAmount: "40", covers: .payable),
            both(.debtPrincipal, bank: "40", counter: .credit, counterAmount: "-40", covers: .receivable),
            both(.transferPrincipal, bank: "40", counter: .credit, counterAmount: "-40", covers: .receivable),
            both(.transferPrincipal, bank: "-40", counter: .cash, counterAmount: "40", covers: nil),
            both(.debtPrincipal, amount: "10", bank: "-50", counter: .credit, counterAmount: "40", covers: nil),
            both(.retainedDeposit, bank: "0", covers: nil),
        ].flatMap { $0 }
    }

    private struct CoverageCase {
        let read: FinancialEngineRead
        let obligation: Obligation
        let coverage: PaidCoverage
    }

    private func coverageCase(_ shape: CoverageShape, _ fixture: FinancialEngineFixture) throws -> CoverageCase {
        let space = fixture.metadata.spaceID
        let account = try Account(metadata: fixture.metadata, name: "Counter", type: shape.counter ?? .cash)
        let unit = try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: space, id: account.id), currency: .usd)
        let money = try Money(shape.amount, currency: .usd)
        let component = try EventComponent(metadata: fixture.metadata, purpose: shape.purpose, amount: money)
        let actual = ScopedReference<EventComponent>(spaceID: space, id: component.id)
        let sides = [(fixture.unit, shape.bank)] + (shape.counter == nil ? [] : [(unit, shape.counterAmount)])
        let movements = try sides.map {
            try AccountMovement(
                metadata: fixture.metadata, component: actual, unit: $0.0, amount: Money($0.1, currency: .usd))
        }
        let event = try LedgerEvent(
            metadata: fixture.metadata,
            dates: DateRoles(financialDate: fixture.day, recordedAt: fixture.metadata.createdAt),
            content: LedgerEventContent(components: [component], movements: movements))
        let ledger = try LedgerBook(
            spaceID: space, accounts: [fixture.account, account], units: [fixture.unit, unit],
            openings: [fixture.opening], events: [event])
        let obligation = try Obligation(
            metadata: fixture.metadata,
            terms: ObligationTerms(direction: shape.direction, due: money, dueDate: fixture.day))
        let coverage = try PaidCoverage(
            metadata: fixture.metadata, obligation: .init(spaceID: space, id: obligation.id), actualComponent: actual,
            amounts: CoverageAmounts(obligationMoney: money, actualMoney: money))
        return CoverageCase(read: try fixture.read(ledger: ledger), obligation: obligation, coverage: coverage)
    }

    @Test(arguments: CoverageShape.all)
    func theForecastRunJudgesCoverageDirectionLikePlanningValidation(_ shape: CoverageShape) throws {
        let fixture = try FinancialEngineFixture()
        let item = try coverageCase(shape, fixture)
        let read = item.read
        var planning = FinancialPlanningRecords()
        planning.obligations = [item.obligation]
        planning.coverage = [item.coverage]
        var forecast = ForecastRecords()
        forecast.obligations = [item.obligation]
        forecast.coverage = [item.coverage]
        let validatePlanning = {
            try read.validatePlanning(
                read: FinancialPlanningRead(basis: read.basis, records: planning), cutoff: fixture.day,
                reportingCurrency: .usd, currentReadBasis: read.basis)
        }
        let runForecast = {
            let captured = try read.forecastRead(
                cutoff: fixture.day, horizon: FinancialDateRange(start: fixture.day, end: fixture.day),
                reportingCurrency: .usd, records: forecast)
            return try ForecastRun.evaluate(read: captured, currentReadBasis: read.basis)
        }
        if shape.accepted {
            #expect(try validatePlanning().calendar.map(\.status) == [.paid])
            let obligation = ForecastSource.obligation(item.coverage.obligation)
            #expect(try !runForecast().flows.contains { $0.source == obligation })
        } else {
            let direction = DomainValidationError.invalidValue("coverage actual direction")
            #expect(throws: direction) { try validatePlanning() }
            #expect(throws: direction) { try runForecast() }
        }
    }
}
