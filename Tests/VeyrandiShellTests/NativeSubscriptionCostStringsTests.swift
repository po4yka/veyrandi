// MemberImportVisibility needs Foundation for the String.LocalizationValue interpolation members;
// the unused_import analyzer does not see member-only uses.
// swiftlint:disable:next unused_import
import Foundation
import Testing

@testable import VeyrandiUI

/// The strings of the cost views of the Subscription costs page that the phrases tests do not assemble: the titles,
/// the share row names, the legend, and the label of the rows control. The views are iOS only, so these tests read
/// the catalog entries through `Localizer` in both languages. `NativeSubscriptionCostPhrasesTests` covers the
/// phrases that take amounts, names, and counts.
@Suite("Subscription cost strings")
struct NativeSubscriptionCostStringsTests {
    private let english = Localizer(locale: englishLocale)
    private let russian = Localizer(locale: russianLocale)

    @Test("The titles and the section words resolve in both languages")
    func titlesResolve() {
        #expect(english("Renewal calendar") == "Renewal calendar")
        #expect(russian("Renewal calendar") == "Календарь продлений")
        #expect(english("Charge stream") == "Charge stream")
        #expect(russian("Charge stream") == "Поток списаний")
        #expect(english("Share of the month") == "Share of the month")
        #expect(russian("Share of the month") == "Доля в месяце")
        #expect(english("What if") == "What if")
        #expect(russian("What if") == "Что если")
        #expect(english("Current plan") == "Current plan")
        #expect(russian("Current plan") == "Текущий план")
        #expect(english("In 12 months") == "In 12 months")
        #expect(russian("In 12 months") == "За 12 месяцев")
        #expect(english("A month") == "A month")
        #expect(russian("A month") == "В месяц")
    }

    @Test("The share rows take the month name in both languages")
    func shareRowsTakeTheMonthName() {
        #expect(english("Of \("September") spending") == "Of September spending")
        #expect(russian("Of \("сентябрь") spending") == "От расходов за сентябрь")
        #expect(english("Of \("September") income") == "Of September income")
        #expect(russian("Of \("сентябрь") income") == "От доходов за сентябрь")
    }

    @Test("The price history legend and the period control label resolve in both languages")
    func legendAndPeriodLabelResolve() {
        #expect(english("Solid: recorded. Dashed: planned.") == "Solid: recorded. Dashed: planned.")
        #expect(russian("Solid: recorded. Dashed: planned.") == "Сплошная линия: записано. Пунктир: план.")
        // The rows control says what it switches; "Show amounts" is the action that un-hides amounts.
        #expect(english("Amounts shown for") == "Amounts shown for")
        #expect(russian("Amounts shown for") == "Суммы показаны за")
        #expect(russian("Show amounts") == "Показать суммы")
    }
}
