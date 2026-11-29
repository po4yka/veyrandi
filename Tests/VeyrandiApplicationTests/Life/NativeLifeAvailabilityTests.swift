import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeLifeAvailabilityTests {
    private func eur(_ text: String) throws -> Money { try Money(text, currency: .eur) }
    private func decimal(_ text: String) throws -> ExactDecimal { try ExactDecimal(text) }

    @Test func quantizingKeepsARepresentableValueAndSkipsAnOverlongOne() throws {
        let third = try ExactRational(decimal("1")).divided(by: ExactRational(decimal("3")))
        let cents = try DecimalQuantization(scale: 2)
        #expect(third.quantizedValueIfRepresentable(using: cents) == (try decimal("0.33")))
        let huge = try ExactRational(decimal("99999999999999999999999999999999999999"))
            .divided(by: ExactRational(decimal("7")))
        let fine = try DecimalQuantization(scale: 20)
        #expect(huge.quantizedValueIfRepresentable(using: fine) == nil)
    }

    @Test func scalingRoundsToTenBillionthsAndSkipsAnImpossibleDivisor() throws {
        #expect(try decimal("10").scaledIfRepresentable(times: 1, over: 3) == (try decimal("3.3333333333")))
        #expect(try decimal("10").scaledIfRepresentable(times: 1, over: 0) == nil)
    }

    @Test func moneyQuantizingNeedsAMoneyQuantity() throws {
        let policy = try DecimalQuantization(scale: 2)
        let money = MoneyCalculations.quantity(try eur("1.005"))
        #expect(MoneyCalculations.moneyIfRepresentable(money, using: policy) == (try eur("1.00")))
        let scalar = ExactQuantity(value: ExactRational(try decimal("1")), unit: .scalar)
        #expect(MoneyCalculations.moneyIfRepresentable(scalar, using: policy) == nil)
    }

    @Test func payAdjustmentsNeedAnOvertimeMultiplierOfOneOrMoreAndAFractionDeduction() throws {
        let valid = try #require(
            PayAdjustments.ifValid(overtimeMultiplier: decimal("1.5"), userDeductionRate: decimal("0.2")))
        #expect(valid.overtimeMultiplier == (try decimal("1.5")))
        #expect(valid.userDeductionRate == (try decimal("0.2")))
        #expect(PayAdjustments.ifValid(overtimeMultiplier: try decimal("0.5"), userDeductionRate: .zero) == nil)
        #expect(PayAdjustments.ifValid(overtimeMultiplier: .one, userDeductionRate: try decimal("2")) == nil)
    }

    @Test func payDefinitionNeedsAPositiveRate() throws {
        let adjustments = try PayAdjustments()
        let valid = try #require(PayDefinition.ifValid(basis: .hourly(eur("20")), adjustments: adjustments))
        #expect(valid.basis == .hourly(try eur("20")))
        #expect(PayDefinition.ifValid(basis: .hourly(try eur("0")), adjustments: adjustments) == nil)
        #expect(PayDefinition.ifValid(basis: .piece(try eur("2"), unitName: " "), adjustments: adjustments) == nil)
    }

    @Test func shiftMinutesBecomeSeconds() throws {
        #expect(NativeShiftDetails.seconds(minutes: try decimal("1.5")) == 90)
        #expect(NativeShiftDetails.seconds(minutes: .zero) == 0)
    }

    @Test func shoppingEstimateSumsTheBasketAndSkipsAnOverflowingLine() throws {
        let now = Date(timeIntervalSince1970: 0)
        let item = NativeShoppingItem(
            name: "Milk", quantity: try decimal("2"), unitPrice: try eur("1.25"), inBasket: true)
        let list = NativeShoppingList(name: "Home", currency: .eur, items: [item], createdAt: now)
        #expect(NativeShoppingEstimate.ifAvailable(list)?.total == (try eur("2.50")))
        let huge = NativeShoppingItem(
            name: "Gold", quantity: try decimal("99999999999999999999999999999999999999"),
            unitPrice: try eur("99999999999999999999999999999999999999"), inBasket: true)
        let broken = NativeShoppingList(name: "Vault", currency: .eur, items: [huge], createdAt: now)
        #expect(NativeShoppingEstimate.ifAvailable(broken) == nil)
    }

    @Test func discountComparisonReadsTheLineOrIsNilOnOverflow() throws {
        let cheap = NativeShoppingItem(
            name: "Milk", quantity: try decimal("2"), unitPrice: try eur("1.25"), discount: try eur("3"))
        #expect(NativeShoppingEstimate.discountExceedsLineIfAvailable(cheap) == true)
        var small = cheap
        small.discount = try eur("1")
        #expect(NativeShoppingEstimate.discountExceedsLineIfAvailable(small) == false)
        var huge = cheap
        huge.quantity = try decimal("99999999999999999999999999999999999999")
        huge.unitPrice = try eur("99999999999999999999999999999999999999")
        #expect(NativeShoppingEstimate.discountExceedsLineIfAvailable(huge) == nil)
    }

    @Test func aBookAcceptsNoJobsOrValidJobsOnly() throws {
        let now = Date(timeIntervalSince1970: 0)
        let valid = NativeJob(name: "Cafe", currency: .eur, createdAt: now)
        let nameless = NativeJob(name: " ", currency: .eur, createdAt: now)
        #expect(NativeLifeBook.acceptsJobs([]))
        #expect(NativeLifeBook.acceptsJobs([valid]))
        #expect(!NativeLifeBook.acceptsJobs([nameless]))
    }
}
