import Foundation
import Testing

@testable import VeyrandiUI

/// The strings of the Subscription costs page and the price history resolve in both interface languages, and the
/// count phrases take the plural form of the language. The views build these phrases with the same keys.
struct NativeSubscriptionPlanStringsTests {
    @Test(
        "The charge count takes the plural form of the language",
        arguments: [
            (0, "0 charges", "0 списаний"), (1, "1 charge", "1 списание"), (2, "2 charges", "2 списания"),
            (5, "5 charges", "5 списаний"), (21, "21 charges", "21 списание"), (22, "22 charges", "22 списания"),
        ])
    func chargeCountUsesThePluralForm(count: Int, english: String, russian: String) {
        #expect(Localizer(locale: englishLocale)("\(count) charges") == english)
        #expect(Localizer(locale: russianLocale)("\(count) charges") == russian)
    }

    @Test(
        "The tied-months phrase takes the plural form of the language",
        arguments: [
            (1, "Largest in 1 month: 10", "Больше всего в 1 месяце: 10"),
            (2, "Largest in 2 months: 10", "Больше всего в 2 месяцах: 10"),
            (5, "Largest in 5 months: 10", "Больше всего в 5 месяцах: 10"),
        ])
    func tiedMonthsUseThePluralForm(count: Int, english: String, russian: String) {
        #expect(Localizer(locale: englishLocale)("Largest in \(count) months: \("10")") == english)
        #expect(Localizer(locale: russianLocale)("Largest in \(count) months: \("10")") == russian)
    }

    @Test(
        "The readout and caption words resolve in both languages",
        arguments: [
            ("planned", "по плану"), ("Average a month", "В среднем за месяц"),
            ("Next 12 months", "Следующие 12 месяцев"), ("Same each month", "Одинаково каждый месяц"),
            ("Planned amount", "Плановая сумма"), ("Largest", "Больше всего"), ("By month", "По месяцам"),
            ("By subscription", "По подпискам"), ("Show the plan", "Показать план"),
            ("In another currency", "В другой валюте"), ("No planned charges", "Плановых списаний нет"),
            ("Price history", "История цены"), ("Today", "Сегодня"),
            ("Planned by subscription", "План по подпискам"),
            (
                "A subscription record is not valid, so the plan cannot be calculated.",
                "Запись подписки содержит ошибку, поэтому план рассчитать нельзя."
            ),
        ])
    func plainWordsResolve(english: String, russian: String) {
        let key = String.LocalizationValue(english)
        #expect(Localizer(locale: englishLocale)(key) == english)
        #expect(Localizer(locale: russianLocale)(key) == russian)
    }

    @Test func phrasesWithArgumentsKeepTheirOrderInRussian() {
        let english = Localizer(locale: englishLocale)
        let russian = Localizer(locale: russianLocale)
        #expect(english("Largest in \("October"): \("EUR 36.89")") == "Largest in October: EUR 36.89")
        #expect(russian("Largest in \("октябрь"): \("36,89 €")") == "Больше всего: октябрь, 36,89 €")
        #expect(
            english("Largest charge: \("Domain renewal"), \("EUR 23.91")")
                == "Largest charge: Domain renewal, EUR 23.91")
        #expect(
            russian("Largest charge: \("Domain renewal"), \("23,91 €")")
                == "Крупнейшее списание: Domain renewal, 23,91 €")
        #expect(english("\("65%") of the 12-month total") == "65% of the 12-month total")
        #expect(russian("\("65 %") of the 12-month total") == "65 % от суммы за 12 месяцев")
        #expect(
            english("\("Oct"), planned \("EUR 36.89"), \("3 charges")") == "Oct, planned EUR 36.89, 3 charges")
        #expect(russian("\("окт"), planned \("36,89 €"), \("3 списания")") == "окт, план 36,89 €, 3 списания")
        #expect(english("No planned charges in \("EUR")") == "No planned charges in EUR")
        #expect(russian("No planned charges in \("EUR")") == "Плановых списаний в EUR нет")
        #expect(english("Planned \("EUR 15.99")") == "Planned EUR 15.99")
        #expect(russian("Planned \("15,99 €")") == "План: 15,99 €")
    }

    @Test func theEndOfThePlanDoesNotDoubleThePeriodOfARussianDate() {
        let english = Localizer(locale: englishLocale)("The plan ends on \("24 September 2027").")
        #expect(Localizer.endingOnce(english) == "The plan ends on 24 September 2027.")
        // A Russian full date ends with the abbreviation "г.", which already ends the sentence.
        let russian = Localizer(locale: russianLocale)("The plan ends on \("24 сентября 2027 г.").")
        #expect(russian == "План заканчивается 24 сентября 2027 г..")
        #expect(Localizer.endingOnce(russian) == "План заканчивается 24 сентября 2027 г.")
    }
}
