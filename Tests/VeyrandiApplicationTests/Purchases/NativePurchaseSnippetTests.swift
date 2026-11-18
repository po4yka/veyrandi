import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

/// The preview of the "Check a purchase" action (rule 8): headphones for 90.00 EUR in Shopping, with 50.00 left in
/// the Shopping budget and 10 days left in its period, today included.
@Suite("Native purchase check preview for Shortcuts and Siri")
struct NativePurchaseSnippetTests {
    private func check(_ price: String, category: Bool = true) throws -> NativePurchaseCheck {
        let budget = try NativeBudgetPaceFixture()
        let shopping = try budget.category("Shopping")
        let plan = try budget.plan(limit: "50", rules: [BudgetSelection(categories: [shopping.reference])])
        let read = try budget.read(plan, [], categories: [shopping.record])
        let input = NativePurchaseCheckInput(
            price: try Money(price, currency: .eur), category: category ? shopping.record.id : nil)
        // 21 Sep in a period of 1–30 Sep: 10 days remain.
        return try NativePurchaseChecks.evaluate(
            input, read: read, rates: [], book: .init(), today: budget.day(9, 21), commitments: Date())
    }

    private func eur(_ amount: String) throws -> Money { try Money(amount, currency: .eur) }

    @Test("90.00 with 50.00 left: over by 40.00 after, 5.00 → 0.00 a day, then Buy now, Wait 1 day, and Skip")
    func preview() throws {
        guard
            case .preview(let envelope, let allowance, let actions) = NativePurchaseSnippet(
                try check("90.00"), amountsHidden: false)
        else {
            Issue.record("No preview")
            return
        }
        guard case .value(let line) = envelope else {
            Issue.record("No budget line")
            return
        }
        #expect(line.envelope.remaining == (try eur("50")))
        #expect(line.after == (try eur("-40.00")))
        // The capacity is what the budget has left: 50.00 ÷ 10 = 5.00 a day before; after, 0.00 and 40.00 short.
        #expect(
            allowance
                == .value(.init(days: 10, before: try eur("5.00"), perDay: try eur("0.00"), shortBy: try eur("40.00"))))
        // 90.00 is in the 1-day tier. The order is fixed and no action is a default.
        #expect(actions == [.buyNow, .wait(days: 1), .skip])
    }

    @Test("Below the first tier Wait is not offered: 24.99 leaves 25.01 and 5.00 → 2.50 a day")
    func belowTheFirstTier() throws {
        guard
            case .preview(let envelope, let allowance, let actions) = NativePurchaseSnippet(
                try check("24.99"), amountsHidden: false)
        else {
            Issue.record("No preview")
            return
        }
        guard case .value(let line) = envelope else {
            Issue.record("No budget line")
            return
        }
        #expect(line.after == (try eur("25.01")))
        // 25.01 ÷ 10 = 2.501, rounded once to 2.50.
        #expect(allowance == .value(.init(days: 10, before: try eur("5.00"), perDay: try eur("2.50"))))
        #expect(actions == [.buyNow, .skip])
    }

    @Test("With no category the budget line is not available; hidden amounts or no check give generic text")
    func gapsAndPrivacy() throws {
        guard
            case .preview(let envelope, let allowance, let actions) = NativePurchaseSnippet(
                try check("90.00", category: false), amountsHidden: false)
        else {
            Issue.record("No preview")
            return
        }
        #expect(envelope == .unavailable(.chooseCategory))
        #expect(allowance == .unavailable(.chooseCategory))
        #expect(actions == [.buyNow, .wait(days: 1), .skip])
        #expect(NativePurchaseSnippet(try check("90.00"), amountsHidden: true) == .generic)
        #expect(NativePurchaseSnippet(nil, amountsHidden: false) == .generic)
    }
}
