import Foundation
import Testing
import VeyrandiCore

/// Worked example: income 1000 and expense 400 in USD give savings 600 and a savings rate of 0.60.
/// A gap that does not touch income, expense or refund rows must not hide that rate.
@Suite struct FinancialReportFlowCompletenessTests {
    private struct Scenario {
        let base: FinancialEngineFixture
        let eurAccount: Account
        let eurUnit: AccountUnit
        let savingsAccount: Account
        let savingsUnit: AccountUnit

        init() throws {
            base = try FinancialEngineFixture()
            eurAccount = try Account(metadata: base.metadata, name: "Synthetic euro bank", type: .bank)
            eurUnit = try AccountUnit(
                metadata: base.metadata, account: .init(spaceID: base.metadata.spaceID, id: eurAccount.id),
                currency: .eur)
            savingsAccount = try Account(metadata: base.metadata, name: "Synthetic euro savings", type: .bank)
            savingsUnit = try AccountUnit(
                metadata: base.metadata, account: .init(spaceID: base.metadata.spaceID, id: savingsAccount.id),
                currency: .eur)
        }

        func usd(_ purpose: ComponentPurpose, _ amount: String, day: Int) throws -> LedgerEvent {
            let money = try Money(amount, currency: .usd)
            let component = try EventComponent(metadata: base.metadata, purpose: purpose, amount: money)
            let movement = try AccountMovement(
                metadata: base.metadata, component: .init(spaceID: base.metadata.spaceID, id: component.id),
                unit: base.unit, amount: purpose == .income ? money : money.negated())
            return try LedgerEvent(
                metadata: base.metadata, dates: .init(financialDate: base.day.adding(days: day)),
                content: .init(components: [component], movements: [movement]))
        }

        /// A 10 EUR component with no reporting rate, held by the euro account only.
        func euro(_ purpose: ComponentPurpose, day: Int) throws -> LedgerEvent {
            let money = try Money("10", currency: .eur)
            let component = try EventComponent(metadata: base.metadata, purpose: purpose, amount: money)
            let movement = try AccountMovement(
                metadata: base.metadata, component: .init(spaceID: base.metadata.spaceID, id: component.id),
                unit: eurUnit, amount: money.negated())
            return try LedgerEvent(
                metadata: base.metadata, dates: .init(financialDate: base.day.adding(days: day)),
                content: .init(components: [component], movements: [movement]))
        }

        /// A 10 EUR transfer between two euro accounts: no flow flag, and no reporting rate for its rows.
        func euroTransfer(day: Int) throws -> LedgerEvent {
            let money = try Money("10", currency: .eur)
            let component = try EventComponent(metadata: base.metadata, purpose: .transferPrincipal, amount: money)
            let ref = ScopedReference(spaceID: base.metadata.spaceID, id: component.id)
            let outgoing = try AccountMovement(
                metadata: base.metadata, component: ref, unit: eurUnit, amount: money.negated())
            let incoming = try AccountMovement(
                metadata: base.metadata, component: ref, unit: savingsUnit, amount: money)
            return try LedgerEvent(
                metadata: base.metadata, dates: .init(financialDate: base.day.adding(days: day)),
                content: .init(components: [component], movements: [outgoing, incoming]))
        }

        /// A 10 USD transfer from the USD account into the euro account: the reporting value is known and
        /// only the cash side of the euro leg has no rate.
        func usdTransferIntoEuro(day: Int) throws -> LedgerEvent {
            let component = try EventComponent(
                metadata: base.metadata, purpose: .transferPrincipal, amount: Money("10", currency: .usd))
            let ref = ScopedReference(spaceID: base.metadata.spaceID, id: component.id)
            let outgoing = try AccountMovement(
                metadata: base.metadata, component: ref, unit: base.unit, amount: Money("-10", currency: .usd))
            let incoming = try AccountMovement(
                metadata: base.metadata, component: ref, unit: eurUnit, amount: Money("8", currency: .eur))
            let accepted = try ExchangeRateBasis(
                pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.8"),
                provenance: .init(source: "Synthetic accepted conversion", date: base.day))
            return try LedgerEvent(
                metadata: base.metadata, dates: .init(financialDate: base.day.adding(days: day)),
                content: .init(
                    components: [component], movements: [outgoing, incoming],
                    annotations: .init(conversionRates: [accepted])))
        }

        func report(
            _ events: [LedgerEvent], period: ClosedRange<Int> = 0...0, cutoff: Int = 5
        ) throws -> FinancialCalculationResult<FinancialReport> {
            let ledger = try LedgerBook(
                spaceID: base.metadata.spaceID, accounts: [base.account, eurAccount, savingsAccount],
                units: [base.unit, eurUnit, savingsUnit],
                openings: [base.opening], events: events)
            let context = try FinancialCalculationContext(
                basis: base.basis, cutoff: base.day.adding(days: cutoff), reportingCurrency: .usd)
            return try FinancialReportEngine.calculate(
                .init(
                    source: .init(context: context, ledger: ledger),
                    query: .init(
                        period: .init(
                            start: base.day.adding(days: period.lowerBound),
                            end: base.day.adding(days: period.upperBound)))),
                currentReadBasis: base.basis)
        }
    }

    private func decimal(_ text: String) throws -> ExactRational { try ExactRational(ExactDecimal(text)) }

    @Test func anUnratedTransferPrincipalRowKeepsTheSavingsRate() throws {
        let scenario = try Scenario()
        let result = try scenario.report([
            scenario.usd(.income, "1000", day: 0), scenario.usd(.expense, "400", day: 0),
            scenario.euroTransfer(day: 0),
        ])
        #expect(result.coverage != .complete)
        let report = try #require(result.value)
        #expect(report.rows.contains { $0.value == nil })
        #expect(report.flowTotalsComplete)
        #expect(report.totals.savingsRate == (try decimal("0.6")))
    }

    @Test func anUnratedExpenseRowHidesTheSavingsRate() throws {
        let scenario = try Scenario()
        let result = try scenario.report([
            scenario.usd(.income, "1000", day: 0), scenario.usd(.expense, "400", day: 0),
            scenario.euro(.expense, day: 0),
        ])
        let report = try #require(result.value)
        #expect(!report.flowTotalsComplete)
        #expect(report.totals.savingsRate == nil)
    }

    @Test func aCashRateGapAloneKeepsTheSavingsRate() throws {
        let scenario = try Scenario()
        let result = try scenario.report([
            scenario.usd(.income, "1000", day: 0), scenario.usd(.expense, "400", day: 0),
            scenario.usdTransferIntoEuro(day: 0),
        ])
        #expect(result.gaps.contains { $0.hasPrefix("report-cash-rate:") })
        let report = try #require(result.value)
        #expect(report.flowTotalsComplete)
        #expect(report.totals.savingsRate == (try decimal("0.6")))
    }

    @Test func anUnrelatedGapKeepsTheRelativeChange() throws {
        let scenario = try Scenario()
        let events = try [
            scenario.usd(.expense, "100", day: 0), scenario.usdTransferIntoEuro(day: 0),
            scenario.usd(.expense, "120", day: 1),
        ]
        let previous = try scenario.report(events, period: 0...0)
        let current = try scenario.report(events, period: 1...1)
        #expect(!previous.gaps.isEmpty)
        let comparison = try FinancialReportEngine.compare(
            previous: previous, current: current, currentReadBasis: scenario.base.basis)
        #expect(comparison.value?.relativeChange == (try decimal("0.2")))
    }

    @Test func aGapInTheSpendingRowsHidesTheRelativeChange() throws {
        let scenario = try Scenario()
        let events = try [
            scenario.usd(.expense, "100", day: 0), scenario.euro(.expense, day: 0),
            scenario.usd(.expense, "120", day: 1),
        ]
        let comparison = try FinancialReportEngine.compare(
            previous: scenario.report(events, period: 0...0), current: scenario.report(events, period: 1...1),
            currentReadBasis: scenario.base.basis)
        #expect(comparison.value?.relativeChange == nil)
    }

    @Test func aCurrentPeriodPastTheCutoffHidesTheRelativeChange() throws {
        let scenario = try Scenario()
        let events = try [scenario.usd(.expense, "100", day: 0), scenario.usd(.expense, "120", day: 1)]
        let previous = try scenario.report(events, period: 0...0, cutoff: 1)
        let current = try scenario.report(events, period: 1...3, cutoff: 1)
        #expect(current.gaps.contains("report-future-period"))
        let comparison = try FinancialReportEngine.compare(
            previous: previous, current: current, currentReadBasis: scenario.base.basis)
        #expect(comparison.value?.relativeChange == nil)
    }
}
