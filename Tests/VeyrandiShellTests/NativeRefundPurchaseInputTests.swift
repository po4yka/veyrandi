import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
@testable import VeyrandiUI

extension NativeEntrySessionTests {
    @Test func sharedRefundInputAssignsTheExactRemainderToThePrimaryPurchase() async throws {
        let (entry, _, _) = try await harness()
        let day = try #require(entry.draft?.date)
        let locale = Locale(identifier: "en_US")
        await entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        let primary = try #require(entry.ledger.book?.events.first)
        await entry.start(date: day, locale: locale)
        await entry.change { $0.amountText = "4.25" }
        await entry.save(amounts: .init(amount: try Money("4.25", currency: .eur)))
        let book = try #require(entry.ledger.book)
        let second = try #require(book.events.first { $0.id != primary.id })
        let total = try Money("10", currency: .eur)
        let context = NativeRefundPurchaseInput.Context(
            primary: primary, total: total, allowExcess: false, read: book, locale: locale, day: day)
        #expect(try NativeRefundPurchaseInput.allocations([], in: context) == nil)
        var split = NativeRefundPurchaseInput(event: second, received: "3.01")
        let parts = try #require(try NativeRefundPurchaseInput.allocations([split], in: context))
        #expect(parts.map(\.purchase) == [second.id, primary.id])
        #expect(parts.map(\.refundAmount) == [try Money("3.01", currency: .eur), try Money("6.99", currency: .eur)])
        #expect(try parts[0].refundAmount.adding(parts[1].refundAmount) == total)
        split.received = "4.26"
        #expect(throws: DomainValidationError.invalidValue("refund amount or date")) {
            try NativeRefundPurchaseInput.allocations([split], in: context)
        }
        let excess = NativeRefundPurchaseInput.Context(
            primary: primary, total: total, allowExcess: true, read: book, locale: locale, day: day)
        #expect(try NativeRefundPurchaseInput.allocations([split], in: excess)?.count == 2)
        #expect(try NativeRefundPurchaseInput.allocations([], in: excess)?.first?.refundAmount == total)
    }
}
