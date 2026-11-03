import Foundation
import Testing
import VeyrandiCore
@testable import VeyrandiPersistence

@Suite("Ledger capital archive format")
struct LedgerWireCapitalArchiveTests {
    @Test("Each corporate action kind returns from the archive with its exact ratio, money, and references")
    func corporateActionKindsReturnExactly() throws {
        let fixture = try NativeLedgerFixture()
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let asset = ScopedReference<Asset>(spaceID: fixture.space, id: .init())
        let kinds: [CorporateActionKind] = try [
            .split(ratio: ExactDecimal("1.5")),
            .distribution(perUnit: Money("0.37", currency: .eur)),
            .conversion(target: .init(spaceID: fixture.space, id: .init()), ratio: ExactDecimal("0.125")),
            .quantityAdjustment(
                position: .init(spaceID: fixture.space, id: .init()), increase: false, quantity: ExactDecimal("3")),
            .quantityAdjustment(
                position: .init(spaceID: fixture.space, id: .init()), increase: true, quantity: ExactDecimal("0.5")),
        ]
        for kind in kinds {
            let action = try CorporateAction(metadata: metadata, asset: asset, date: fixture.day, kind: kind)
            #expect(try WireArchiveJSON.roundTrip(LedgerWireCorporateAction(action)).value() == action)
        }
    }

    @Test("An archived split with a zero ratio is refused by the corporate action rules")
    func zeroSplitRatioIsRefused() throws {
        let fixture = try NativeLedgerFixture()
        let action = try CorporateAction(
            metadata: .init(spaceID: fixture.space, createdAt: fixture.instant),
            asset: .init(spaceID: fixture.space, id: .init()), date: fixture.day, kind: .split(ratio: ExactDecimal("2"))
        )
        let damaged = try WireArchiveJSON.replacing(
            ["kind", "split", "_0"], with: "0", in: LedgerWireCorporateAction(action))
        #expect(throws: DomainValidationError.outOfRange("corporate action quantity")) { try damaged.value() }
    }

    @Test("Each corporate basis treatment returns from the archive with its lots and exact costs")
    func lotAdjustmentsReturnExactly() throws {
        let fixture = try NativeLedgerFixture()
        let cost = ExactQuantity(value: ExactRational(try ExactDecimal("1250.40")), unit: .money(.eur))
        let lots = try [
            CostInventoryLot(
                lot: .init(spaceID: fixture.space, id: .init()), acquired: fixture.day, quantity: ExactDecimal("10"),
                cost: cost),
            CostInventoryLot(
                lot: .init(spaceID: fixture.space, id: .init()), acquired: fixture.day, quantity: ExactDecimal("0"),
                cost: nil),
        ]
        let treatments: [CorporateBasisTreatment] = try [
            .preserve, .fraction(ExactDecimal("0.25")), .replacement(cost), .replacement(nil), .unknown,
        ]
        for basis in treatments {
            let adjustment = CorporateLotAdjustment(
                action: .init(spaceID: fixture.space, id: .init()), lots: lots, basis: basis)
            #expect(try WireArchiveJSON.roundTrip(LedgerWireCorporateLots(adjustment)).value() == adjustment)
        }
    }

    @Test("An archived lot cost without a currency is refused")
    func lotCostWithoutCurrencyIsRefused() throws {
        let fixture = try NativeLedgerFixture()
        let cost = ExactQuantity(value: ExactRational(try ExactDecimal("99.90")), unit: .money(.eur))
        let adjustment = CorporateLotAdjustment(
            action: .init(spaceID: fixture.space, id: .init()),
            lots: [
                try CostInventoryLot(
                    lot: .init(spaceID: fixture.space, id: .init()), acquired: fixture.day,
                    quantity: ExactDecimal("4"), cost: cost)
            ], basis: .replacement(cost))
        let lot = try WireArchiveJSON.replacing(
            ["lots", "0", "cost", "currency"], with: nil, in: LedgerWireCorporateLots(adjustment))
        #expect(throws: LedgerPersistenceError.invalidArchive) { try lot.value() }
        let basis = try WireArchiveJSON.replacing(
            ["basis", "replacement", "_0", "currency"], with: nil, in: LedgerWireCorporateLots(adjustment))
        #expect(throws: LedgerPersistenceError.invalidArchive) { try basis.value() }
    }

    @Test("A debt plan returns from the archive with its accounts, terms, fees, and every settlement kind")
    func debtPlanReturnsExactly() throws {
        let plan = try Self.plan(NativeLedgerFixture())
        let restored = try WireArchiveJSON.roundTrip(LedgerWireDebtPlan(plan)).value()
        #expect(restored == plan)
        #expect(restored.settlements.first?.actualParts.map(\.portion) == [.principal, .interest, .fees])
        let converted = try #require(restored.settlements.dropFirst().first)
        #expect(converted.settlement.amounts.exchangeRate?.rate == (try ExactDecimal("0.8")))
        #expect(converted.settlement.amounts.actualMoney == (try Money("125", currency: .usd)))
        #expect(restored.policy.initialFees == (try Money("10", currency: .eur)))
    }

    @Test(
        "An archived debt plan with an unknown code is refused",
        arguments: [
            (["debt", "direction"], "lent"),
            (["dayCount"], "actual366"),
            (["settlements", "0", "parts", "0", "portion"], "penalty"),
        ])
    func unknownDebtCodeIsRefused(path: [String], code: String) throws {
        let wire = LedgerWireDebtPlan(try Self.plan(NativeLedgerFixture()))
        let damaged = try WireArchiveJSON.replacing(path, with: code, in: wire)
        #expect(throws: LedgerPersistenceError.invalidArchive) { try damaged.value() }
    }

    @Test("An archived negative debt rate is refused by the debt terms rules")
    func negativeDebtRateIsRefused() throws {
        let wire = LedgerWireDebtPlan(try Self.plan(NativeLedgerFixture()))
        let damaged = try WireArchiveJSON.replacing(["terms", "1", "annualRate"], with: "-0.01", in: wire)
        #expect(throws: DomainValidationError.outOfRange("debt rate")) { try damaged.value() }
    }

    /// A 1200 EUR loan: two rate periods, one later fee, a split cash payment of 100 EUR, a 125 USD payment at
    /// 0.8 that settles 100 EUR, a 2.50 waiver, and a 20 write-off.
    private static func plan(_ fixture: NativeLedgerFixture) throws -> DebtPlan {
        let space = fixture.space
        let metadata = try RecordMetadata(spaceID: space, createdAt: fixture.instant)
        let debt = try Debt(
            metadata: metadata,
            definition: .init(
                name: "Synthetic car loan", direction: .owed, principal: Money("1200", currency: .eur),
                liabilityAccount: .init(spaceID: space, id: fixture.sourceUnit.id),
                repaymentTarget: .init(spaceID: space, id: .init())))
        let owner = ScopedReference<Debt>(spaceID: space, id: debt.id)
        let midYear = try FinancialDate(year: 2026, month: 10, day: 31)
        let yearEnd = try FinancialDate(year: 2026, month: 12, day: 31)
        let terms = try [
            DebtTerms(
                metadata: metadata, debt: owner, effective: .init(start: fixture.day, end: midYear),
                annualRate: ExactDecimal("0.049")),
            DebtTerms(
                metadata: metadata, debt: owner, effective: .init(start: midYear, end: yearEnd),
                annualRate: ExactDecimal("0.0525")),
        ]
        let zero = try Money("0", currency: .eur)
        let cash = ScopedReference<EventComponent>(spaceID: space, id: .init())
        let paid = DatedDebtSettlement(
            try DebtSettlement(
                metadata: metadata, debt: owner, kind: .payment(cash),
                amounts: .init(
                    principal: Money("80", currency: .eur), interest: Money("15", currency: .eur),
                    fees: Money("5", currency: .eur), actualMoney: Money("100", currency: .eur))),
            date: midYear,
            actualParts: try [
                DebtActualPart(component: cash, actualMoney: Money("80", currency: .eur), portion: .principal),
                DebtActualPart(component: cash, actualMoney: Money("15", currency: .eur), portion: .interest),
                DebtActualPart(component: cash, actualMoney: Money("5", currency: .eur), portion: .fees),
            ])
        let foreign = ScopedReference<EventComponent>(spaceID: space, id: .init())
        let rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.8"),
            provenance: .init(source: "Manual", date: yearEnd, observedAt: fixture.instant, manualOverride: true))
        let converted = DatedDebtSettlement(
            try DebtSettlement(
                metadata: metadata, debt: owner, kind: .payment(foreign),
                amounts: .init(
                    principal: Money("100", currency: .eur), interest: zero, fees: zero,
                    actualMoney: Money("125", currency: .usd), exchangeRate: rate)),
            date: yearEnd,
            actualParts: [try DebtActualPart(component: foreign, actualMoney: Money("125", currency: .usd))])
        let waiver = DatedDebtSettlement(
            try DebtSettlement(
                metadata: metadata, debt: owner, kind: .waiver,
                amounts: .init(principal: zero, interest: Money("2.50", currency: .eur), fees: zero)),
            date: yearEnd)
        let writeOff = DatedDebtSettlement(
            try DebtSettlement(
                metadata: metadata, debt: owner, kind: .writeOff,
                amounts: .init(principal: Money("20", currency: .eur), interest: zero, fees: zero)),
            date: yearEnd)
        return try DebtPlan(
            debt: debt, opened: fixture.day, terms: terms, settlements: [paid, converted, waiver, writeOff],
            fees: [DatedDebtFee(date: midYear, amount: Money("1.20", currency: .eur))],
            policy: .init(dayCount: .actual360, accrual: .datedTerms, initialFees: Money("10", currency: .eur)))
    }
}
