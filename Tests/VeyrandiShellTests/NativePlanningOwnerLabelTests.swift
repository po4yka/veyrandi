import Foundation
import Testing
import VeyrandiUI

struct NativePlanningOwnerLabelTests {
    @Test(arguments: ["en_US", "ru_RU"])
    func hiddenLabelsNeverIncludeFinancialNames(localeIdentifier: String) {
        let locale = Locale(identifier: localeIdentifier)
        let original = "Fund EUR 900 – spent 12500 ₽"
        let budget = NativePlanningOwnerLabel.text(original, kind: .budget, hidden: true, locale: locale)
        let goal = NativePlanningOwnerLabel.text(original, kind: .goal, hidden: true, locale: locale)
        #expect(budget == (localeIdentifier == "ru_RU" ? "Бюджет" : "Budget"))
        #expect(goal == (localeIdentifier == "ru_RU" ? "Цель" : "Goal"))
        #expect(!budget.contains(original))
        #expect(!goal.contains(original))
    }
    @Test(arguments: ["", "Fund EUR 900 – spent 12500 ₽", "  Exact original name  "])
    func showingAgainRetainsTheExactOwnerName(original: String) {
        let locale = Locale(identifier: "en_US")
        #expect(NativePlanningOwnerLabel.text(original, kind: .budget, hidden: false, locale: locale) == original)
        #expect(NativePlanningOwnerLabel.text(original, kind: .goal, hidden: false, locale: locale) == original)
    }
}
