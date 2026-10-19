import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiUI

/// The phrases of the cost views in both languages, assembled by the code that the views call. Every amount is
/// calculated by hand from the preview plan: a saving of 100.00 over 12 months is 8.333... a month, which shows as
/// 8.33.
@Suite("Subscription cost phrases")
struct NativeSubscriptionCostPhrasesTests {
    private let english = NativeSubscriptionCostPhrases(locale: englishLocale)
    private let russian = NativeSubscriptionCostPhrases(locale: russianLocale)

    private func eur(_ amount: String) throws -> Money { try Money(amount, currency: .eur) }

    // MARK: Approximate sign

    @Test func anEstimatedAmountCarriesTheApproximateSignOnce() throws {
        let money = try eur("8.33")
        #expect(english.amount(money) == "€8.33")
        #expect(english.amount(money, estimated: true) == "≈\u{00A0}€8.33")
        #expect(russian.amount(money, estimated: true) == "≈\u{00A0}8,33\u{00A0}€")
    }

    // MARK: What if

    @Test func theWhatIfHeadlineHedgesTheMonthOnceWithTheWordAbout() throws {
        let headline = english.whatIfHeadline(saving: try eur("100.00"), perMonth: try eur("8.33"))
        #expect(headline == "Save €100.00 in 12 months, about €8.33 a month")
        #expect(!headline.contains("≈"))
        let russianHeadline = russian.whatIfHeadline(saving: try eur("100.00"), perMonth: try eur("8.33"))
        #expect(russianHeadline == "Экономия 100,00\u{00A0}€ за 12 месяцев, около 8,33\u{00A0}€ в месяц")
        #expect(!russianHeadline.contains("≈"))
    }

    @Test func anExactMonthReadsTheSameWay() throws {
        #expect(
            english.whatIfHeadline(saving: try eur("119.88"), perMonth: try eur("9.99"))
                == "Save €119.88 in 12 months, about €9.99 a month")
    }

    @Test func aMonthThatCannotBeShownSaysUnavailable() throws {
        #expect(
            english.whatIfHeadline(saving: try eur("119.88"), perMonth: nil)
                == "Save €119.88 in 12 months, about Unavailable a month")
    }

    @Test func theWhatIfPromptAndLabelKeepTheirOrder() {
        // A switch that is on keeps the subscription in the plan; the prompt tells the person to turn one off.
        #expect(english.whatIfPrompt == "Turn a subscription off to see the plan without it.")
        #expect(russian.whatIfPrompt == "Выключите подписку, чтобы увидеть план без неё.")
        #expect(
            english.whatIfLabel(current: "a", remaining: "b", saving: "c") == "Current plan a; what if b; saving c")
        #expect(
            russian.whatIfLabel(current: "a", remaining: "b", saving: "c")
                == "Текущий план a; если исключить: b; экономия c")
    }

    // MARK: Share of the month

    @Test func theShareDetailNamesTheAverageMonthAsPlanned() {
        #expect(english.shareDetail(part: "€36.89", base: "€1,378.22") == "Planned €36.89 of €1,378.22")
        #expect(
            russian.shareDetail(part: "36,89\u{00A0}€", base: "1\u{00A0}378,22\u{00A0}€")
                == "План: 36,89\u{00A0}€ из 1\u{00A0}378,22\u{00A0}€")
    }

    // MARK: Charge stream

    @Test func aStreamRowWithoutAPriceChangeIsOnePlannedSentence() {
        #expect(
            english.streamLabel(
                name: "Music streaming", charges: "12 charges", first: "Oct 28", last: "Sep 28", changes: [])
                == "Music streaming, planned: 12 charges, Oct 28 to Sep 28")
        #expect(
            russian.streamLabel(
                name: "Music streaming", charges: "12 списаний", first: "28 окт.", last: "28 сент.", changes: [])
                == "Music streaming, по плану: 12 списаний, с 28 окт. по 28 сент.")
    }

    @Test func aStreamRowWithOnePriceChangeNamesItOnce() {
        let change = NativeSubscriptionCostPhrases.PriceChange(price: "€15.99", day: "Nov 22")
        let label = english.streamLabel(
            name: "Video streaming", charges: "12 charges", first: "Oct 22", last: "Sep 22", changes: [change])
        #expect(label == "Video streaming, planned: 12 charges, Oct 22 to Sep 22; price changes to €15.99 on Nov 22")
        let russianChange = NativeSubscriptionCostPhrases.PriceChange(price: "15,99\u{00A0}€", day: "22 нояб.")
        let russianLabel = russian.streamLabel(
            name: "Video streaming", charges: "12 списаний", first: "22 окт.", last: "22 сент.",
            changes: [russianChange])
        #expect(
            russianLabel
                == "Video streaming, по плану: 12 списаний, с 22 окт. по 22 сент.; "
                + "новая цена: 15,99\u{00A0}€ с 22 нояб.")
    }

    @Test func severalPriceChangesJoinAsAListAndTheClauseIsNotRepeated() {
        let changes = [
            NativeSubscriptionCostPhrases.PriceChange(price: "€15.99", day: "Nov 22"),
            NativeSubscriptionCostPhrases.PriceChange(price: "€17.99", day: "Mar 22"),
        ]
        let label = english.streamLabel(
            name: "Video streaming", charges: "12 charges", first: "Oct 22", last: "Sep 22", changes: changes)
        #expect(
            label
                == "Video streaming, planned: 12 charges, Oct 22 to Sep 22; "
                + "price changes to €15.99 on Nov 22 and €17.99 on Mar 22")
        #expect(label.components(separatedBy: "price changes to").count == 2)
        #expect(label.components(separatedBy: ";").count == 2)
        let russianChanges = [
            NativeSubscriptionCostPhrases.PriceChange(price: "15,99\u{00A0}€", day: "22 нояб."),
            NativeSubscriptionCostPhrases.PriceChange(price: "17,99\u{00A0}€", day: "22 марта"),
        ]
        let russianLabel = russian.streamLabel(
            name: "Video streaming", charges: "12 списаний", first: "22 окт.", last: "22 сент.",
            changes: russianChanges)
        #expect(
            russianLabel
                == "Video streaming, по плану: 12 списаний, с 22 окт. по 22 сент.; "
                + "новая цена: 15,99\u{00A0}€ с 22 нояб. и 17,99\u{00A0}€ с 22 марта")
        #expect(russianLabel.components(separatedBy: "новая цена").count == 2)
    }
}
