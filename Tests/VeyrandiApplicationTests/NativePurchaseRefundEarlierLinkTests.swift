import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativePurchaseRefundEarlierLinkTests {
    @Test func aRefundNamedEarlierReducesWhatIsLeftEvenWithoutAllocationLinks() throws {
        let fixture = try NativeRecordFixture()
        let purchase = try fixture.event(.expense, "60")
        let refund = try fixture.event(.refund, "20")
        let unrelated = try fixture.event(.refund, "5")
        let book = try fixture.book([purchase, refund, unrelated])
        #expect(try NativePurchaseRefund.remaining(of: purchase, in: book) == fixture.eur("60"))
        #expect(try NativePurchaseRefund.remaining(of: purchase, earlier: [refund.id], in: book) == fixture.eur("40"))
        #expect(try NativePurchaseRefund.overRefund(of: purchase, earlier: [refund.id], in: book) == nil)
    }

    @Test func manuallyNamedRefundsCanExceedThePurchase() throws {
        let fixture = try NativeRecordFixture()
        let purchase = try fixture.event(.expense, "30")
        let first = try fixture.event(.refund, "20")
        let second = try fixture.event(.refund, "15")
        let book = try fixture.book([purchase, first, second])
        let earlier = [first.id, second.id]
        #expect(try NativePurchaseRefund.remaining(of: purchase, earlier: earlier, in: book) == fixture.eur("-5"))
        #expect(try NativePurchaseRefund.overRefund(of: purchase, earlier: earlier, in: book) == fixture.eur("5"))
    }

    @Test func aRateDifferenceNeedsTheAcceptedRateOfTheRefundedAmount() throws {
        let fixture = try NativeRecordFixture()
        let metadata = try fixture.metadata
        let rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.5"),
            provenance: .init(source: "Accepted", date: fixture.day))
        let component = try EventComponent(metadata: metadata, purpose: .expense, amount: Money("100", currency: .usd))
        let movement = try AccountMovement(
            metadata: metadata, component: .init(spaceID: fixture.space, id: component.id),
            unit: fixture.base.sourceUnit, amount: fixture.eur("-50"))
        let purchase = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: fixture.day, recordedAt: fixture.base.instant),
            content: .init(
                components: [component], movements: [movement], annotations: .init(conversionRates: [rate])))
        let book = try fixture.book([purchase])
        #expect(NativePurchaseRefund.creditCurrency(of: purchase, in: book) == .eur)
        #expect(
            throws: DomainValidationError.missingReference("accepted conversion basis")
        ) {
            try NativePurchaseRefund.rateDifference(
                of: purchase, amount: fixture.eur("10"), credited: fixture.eur("10"), in: book)
        }
    }
}
