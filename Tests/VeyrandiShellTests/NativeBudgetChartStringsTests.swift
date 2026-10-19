// MemberImportVisibility needs Foundation for the String.LocalizationValue interpolation members;
// the unused_import analyzer does not see member-only uses.
// swiftlint:disable:next unused_import
import Foundation
import Testing

@testable import VeyrandiUI

/// The strings of the budget pace chart and the budget bar. The views are iOS only, so these tests read the same
/// catalog entries through `Localizer` in both languages. Each phrase takes its amount as one argument, because
/// Russian puts the word before or after it.
@Suite("Budget chart strings")
struct NativeBudgetChartStringsTests {
    private let english = Localizer(locale: englishLocale)
    private let russian = Localizer(locale: russianLocale)

    @Test("A status phrase takes the amount in both languages")
    func statusPhrasesTakeTheAmount() {
        let amountEn = "EUR 6.90"
        let amountRu = "6,90 €"
        #expect(english("\(amountEn) left") == "EUR 6.90 left")
        #expect(russian("\(amountRu) left") == "Осталось 6,90 €")
        #expect(english("Over \(amountEn)") == "Over EUR 6.90")
        #expect(russian("Over \(amountRu)") == "Перерасход 6,90 €")
        #expect(english("Total \(amountEn)") == "Total EUR 6.90")
        #expect(russian("Total \(amountRu)") == "Всего 6,90 €")
    }

    @Test("The spoken summary takes the spending, the limit, and the day in that order")
    func summaryKeepsTheOrderOfItsArguments() {
        let spent = "66.80 euros"
        let limit = "400.00 euros"
        let day = "24 September 2026"
        #expect(
            english("Spent \(spent) of the \(limit) limit through \(day)")
                == "Spent 66.80 euros of the 400.00 euros limit through 24 September 2026")
        #expect(
            russian("Spent \(spent) of the \(limit) limit through \(day)")
                == "Потрачено 66.80 euros из лимита 400.00 euros по 24 September 2026")
    }

    @Test("The titles and the stepper labels resolve in both languages")
    func titlesAndStepperLabelsResolve() {
        #expect(english("Cumulative spending") == "Cumulative spending")
        #expect(russian("Cumulative spending") == "Накопленные расходы")
        #expect(english("Previous period") == "Previous period")
        #expect(russian("Previous period") == "Предыдущий период")
        #expect(english("Next period") == "Next period")
        #expect(russian("Next period") == "Следующий период")
    }

    @Test("The names of the ends of the period stepper resolve in both languages")
    func stepperEndsResolve() {
        #expect(english("Earliest period") == "Earliest period")
        #expect(russian("Earliest period") == "Самый ранний период")
        #expect(english("Latest period") == "Latest period")
        #expect(russian("Latest period") == "Самый поздний период")
        #expect(english("Current period") == "Current period")
        #expect(russian("Current period") == "Текущий период")
    }
}
