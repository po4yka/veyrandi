import Foundation
import Testing
import VeyrandiUI

struct NativePlanningOwnerLabelTests {
    @Test(arguments: ["en_US", "ru_RU"])
    func hiddenLabelsKeepTheNameWithoutDigits(localeIdentifier: String) {
        let locale = Locale(identifier: localeIdentifier)
        let original = "Fund EUR 900 – spent 12500 ₽"
        let budget = NativePlanningOwnerLabel.text(original, kind: .budget, hidden: true, locale: locale)
        let goal = NativePlanningOwnerLabel.text(original, kind: .goal, hidden: true, locale: locale)
        #expect(budget == "Fund EUR ••• – spent ••••• ₽")
        #expect(goal == budget)
        #expect(!budget.contains { $0.isNumber })
    }
    @Test(arguments: ["", "Fund EUR 900 – spent 12500 ₽", "  Exact original name  "])
    func showingAgainRetainsTheExactOwnerName(original: String) {
        let locale = Locale(identifier: "en_US")
        #expect(NativePlanningOwnerLabel.text(original, kind: .budget, hidden: false, locale: locale) == original)
        #expect(NativePlanningOwnerLabel.text(original, kind: .goal, hidden: false, locale: locale) == original)
    }
}
