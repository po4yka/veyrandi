import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiUI

@Suite("Ask AI suggestion text")
struct NativeConversationProvenanceTests {
    private let english = Localizer(locale: .init(identifier: "en_US"))
    private let russian = Localizer(locale: .init(identifier: "ru_RU"))

    @Test("A fall names the category, and shows its figure only when amounts are visible")
    func fell() throws {
        let fell = NativeAskAISuggestion.fell(category: "Taxi", change: try Money("12.50", currency: .eur))
        let shown = NativeAskAISuggestionText.question(fell, hidden: false, say: english)
        #expect(shown.hasPrefix("Why did Taxi fall by ") && shown.contains("12.50"))
        #expect(NativeAskAISuggestionText.question(fell, hidden: true, say: english) == "Why did Taxi fall?")
        #expect(NativeAskAISuggestionText.sent(fell, say: english) == "Why did Taxi fall?")
    }

    @Test("The largest category and the subscriptions show their figure in brackets when visible")
    func shownFigures() throws {
        let largest = NativeAskAISuggestion.largest(category: "Rent", amount: try Money("700.00", currency: .eur))
        let largestText = NativeAskAISuggestionText.question(largest, hidden: false, say: english)
        #expect(largestText.hasPrefix("Why is Rent my largest category (") && largestText.contains("700.00"))
        #expect(largestText.hasSuffix(")?"))
        let subscriptions = NativeAskAISuggestion.subscriptions(try Money("9.99", currency: .eur))
        let text = NativeAskAISuggestionText.question(subscriptions, hidden: false, say: english)
        #expect(text.hasPrefix("What do my subscriptions cost in the next 30 days (") && text.contains("9.99"))
    }

    @Test("The sent question never has a figure")
    func sentHasNoFigure() throws {
        let amount = try Money("44.44", currency: .eur)
        for suggestion in [
            NativeAskAISuggestion.spending, .rose(category: "A", change: amount), .fell(category: "A", change: amount),
            .largest(category: "A", amount: amount), .subscriptions(amount),
        ] {
            #expect(!NativeAskAISuggestionText.sent(suggestion, say: english).contains("44"))
            #expect(!NativeAskAISuggestionText.sent(suggestion, say: russian).contains("44"))
        }
    }

    @Test("Emphasis is the category and the figure, and only the category in hidden mode")
    func emphasis() throws {
        let amount = try Money("30.00", currency: .eur)
        let figure = english.money(amount)
        #expect(NativeAskAISuggestionText.emphasis(.spending, hidden: false, say: english).isEmpty)
        #expect(NativeAskAISuggestionText.emphasis(.spending, hidden: true, say: english).isEmpty)
        for suggestion in [
            NativeAskAISuggestion.rose(category: "Food", change: amount), .fell(category: "Food", change: amount),
            .largest(category: "Food", amount: amount),
        ] {
            #expect(NativeAskAISuggestionText.emphasis(suggestion, hidden: false, say: english) == ["Food", figure])
            #expect(NativeAskAISuggestionText.emphasis(suggestion, hidden: true, say: english) == ["Food"])
        }
        let subscriptions = NativeAskAISuggestion.subscriptions(amount)
        #expect(NativeAskAISuggestionText.emphasis(subscriptions, hidden: false, say: english) == [figure])
        #expect(NativeAskAISuggestionText.emphasis(subscriptions, hidden: true, say: english).isEmpty)
    }
}
