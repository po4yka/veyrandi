#if os(iOS)
    import Foundation
    import Testing
    import VeyrandiApplication
    import VeyrandiCore
    @testable import VeyrandiUI

    /// The main budget card of Planning states the even-pace amount once and warns when the spending is ahead of
    /// it (DESIGN.md section 5, even-pace rule). Each expected value is calculated by hand from the fixture: a
    /// EUR 400.00 September budget read on 24 September, so the even pace without planned payments is
    /// 400 × 24 / 30 = EUR 320.00.
    @MainActor struct NativeBudgetLeadCardTests {
        private let english = Locale(identifier: "en_US")

        private func eur(_ text: String) throws -> Money { try Money(text, currency: .eur) }

        private func lead(
            _ expenses: [NativeBudgetPreviewFixture.Expense], planned: (amount: String, currency: Currency)? = nil
        ) throws -> NativePlanningLead {
            try #require(NativeBudgetPreviewFixture.lead(expenses: expenses, planned: planned)).lead
        }

        @Test func spendingUnderTheEvenPaceIsOnPace() throws {
            let even = try #require(try lead(NativeBudgetPreviewFixture.underTheLimit).pace.even)
            #expect(even.amount?.money == (try eur("320.00")))
            #expect(even.status == .onPace)
        }

        @Test func spendingAboveTheEvenPaceIsAheadByTheDifference() throws {
            let card = try lead(NativeBudgetPreviewFixture.aheadOfPace)
            let even = try #require(card.pace.even)
            guard case .ahead(let excess) = even.status else {
                Issue.record("EUR 350.00 against EUR 320.00 must be ahead, not \(even.status).")
                return
            }
            #expect(excess.money == (try eur("30.00")))
            #expect(card.remaining?.money == (try eur("50.00")))
        }

        @Test func aPlannedPaymentCountsInFullOnItsDay() throws {
            // 100 on the 5th and 300 × 24 / 30 spread: 340.00.
            let card = try lead(NativeBudgetPreviewFixture.underTheLimit, planned: ("100", .eur))
            let even = try #require(card.pace.even)
            #expect(even.amount?.money == (try eur("340.00")))
        }

        @Test func aPlannedPaymentWithNoRateLeavesThePaceUnknown() throws {
            #expect(try lead(NativeBudgetPreviewFixture.underTheLimit, planned: ("100", .usd)).pace.even == nil)
        }

        @Test func anOverBudgetHasNoRemainingAndStatesTheAmountOver() throws {
            let card = try lead(NativeBudgetPreviewFixture.overTheLimit)
            #expect(card.remaining == nil)
            #expect(card.pace.overBy?.money == (try eur("107.72")))
        }

        @Test func theEvenPaceWordsCarryTheExactAmount() throws {
            let quantity = ExactQuantity(value: ExactRational(try ExactDecimal("30.00")), unit: .money(.eur))
            let figure = try #require(NativeBudgetFigure(quantity))
            #expect(NativeBudgetPaceText.evenPace(figure, locale: english) == "Even pace: €30.00")
            #expect(NativeBudgetPaceText.ahead(figure, locale: english) == "Ahead of even pace by €30.00")
        }

        @Test func theCardNameHidesWithTheAmounts() throws {
            let plan = try #require(NativeBudgetPreviewFixture.lead(expenses: [])).plan
            #expect(NativeBudgetLeadName.text(plan, hidden: false, locale: english) == "Food")
            #expect(NativeBudgetLeadName.text(plan, hidden: true, locale: english) == "Budget")
        }
    }
#endif
