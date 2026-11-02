import Foundation
import SwiftUI
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiUI

private func summary(
    _ entries: [(String, String?)], noun: NativeCaptureSummary.Noun = .expense, count: Int? = nil,
    remaining: Int = 0, category: String? = nil, notUnderstood: Int = 0
) throws -> NativeCaptureSummary {
    try NativeCaptureSummaryFixture.make(
        entries.map { ($0.0, try $0.1.map { try Money($0, currency: .eur) }) }, noun: noun,
        count: count ?? entries.count, remaining: remaining, category: category, notUnderstood: notUnderstood)
}

private func sentence(_ summary: NativeCaptureSummary, _ locale: Locale) -> String {
    String(NativeCaptureSummaryText(summary: summary, locale: locale, tint: .blue).attributed.characters)
}

/// Builds summaries through the public review rules, so the sentence reads the same values as the review.
enum NativeCaptureSummaryFixture {
    static func make(
        _ entries: [(String, Money?)], noun: NativeCaptureSummary.Noun, count: Int, remaining: Int,
        category: String?, notUnderstood: Int
    ) throws -> NativeCaptureSummary {
        let space = SpaceID()
        let metadata = try RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 0))
        let account = try Account(metadata: metadata, name: "Card", type: .bank)
        let unit = try AccountUnit(metadata: metadata, account: .init(spaceID: space, id: account.id), currency: .eur)
        let today = try FinancialDate(year: 2026, month: 9, day: 24)
        let names = entries.map(\.0) + (0..<max(0, count - entries.count)).map { "extra \($0)" }
        let cards = names.enumerated().map { index, name in
            let amount = index < entries.count ? entries[index].1?.amount : ExactDecimal.one
            return NativeCaptureCard(
                item: .init(
                    kind: noun == .income ? .income : .expense, name: name, amount: amount, date: today, quote: name),
                categoryName: category)
        }
        let selected = Set(cards.prefix(entries.count).filter { $0.item.amount != nil }.map(\.id))
        return NativeCaptureReview.summary(
            cards, selected: selected, unit: unit, hidden: false, notUnderstood: notUnderstood)
    }
}

struct NativeCaptureSummaryTextTests {
    @Test func twoExpensesInOneCategoryNameTheirAmountsAndTheChip() throws {
        let value = try summary([("coffee", "4.50"), ("lunch", "12.00")], category: "Eating out")
        #expect(
            sentence(value, englishLocale)
                == "Two expenses: coffee €4.50 and lunch €12.00, both \u{2009}Eating out\u{2009}.")
        let russian = sentence(value, russianLocale)
        #expect(russian.hasPrefix("Два расхода: coffee 4,50"))
        #expect(russian.contains(" и lunch 12,00"))
        #expect(russian.contains(", оба в \u{2009}Eating out\u{2009}."))
    }

    @Test func oneIncomeHasNoChip() throws {
        let value = try summary([("salary", "2400.00")], noun: .income, category: "Salary")
        #expect(sentence(value, englishLocale) == "One income: salary €2,400.00.")
    }

    @Test func manyItemsGiveTheCountAndTwoNames() throws {
        let value = try summary([("coffee", "4"), ("taxi", "9")], count: 5)
        #expect(sentence(value, englishLocale) == "5 expenses: coffee, taxi, and 3 more.")
        #expect(sentence(value, russianLocale) == "5 расходов: coffee, taxi и ещё 3.")
    }

    @Test func notUnderstoodIsASecondSentence() throws {
        let value = try summary([("coffee", "4.50"), ("taxi", nil)], notUnderstood: 1)
        #expect(sentence(value, englishLocale) == "Two expenses: coffee €4.50 and taxi. 1 not understood.")
        #expect(sentence(value, russianLocale).hasSuffix(" Не распознано: 1."))
    }
}
