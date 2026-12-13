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
        let fell = NativeAskAISuggestion.fell(
            category: "Taxi", change: try Money("12.50", currency: .eur), estimated: false)
        let shown = NativeAskAISuggestionText.question(fell, hidden: false, say: english)
        #expect(shown.hasPrefix("Why did Taxi fall by ") && shown.contains("12.50"))
        #expect(NativeAskAISuggestionText.question(fell, hidden: true, say: english) == "Why did Taxi fall?")
        #expect(NativeAskAISuggestionText.sent(fell, say: english) == "Why did Taxi fall?")
    }

    @Test("The largest category and the subscriptions show their figure in brackets when visible")
    func shownFigures() throws {
        let largest = NativeAskAISuggestion.largest(
            category: "Rent", amount: try Money("700.00", currency: .eur), estimated: false)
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
            NativeAskAISuggestion.spending, .rose(category: "A", change: amount, estimated: false),
            .fell(category: "A", change: amount, estimated: false),
            .largest(category: "A", amount: amount, estimated: false), .subscriptions(amount),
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
            NativeAskAISuggestion.rose(category: "Food", change: amount, estimated: false),
            .fell(category: "Food", change: amount, estimated: false),
            .largest(category: "Food", amount: amount, estimated: false),
        ] {
            #expect(NativeAskAISuggestionText.emphasis(suggestion, hidden: false, say: english) == ["Food", figure])
            #expect(NativeAskAISuggestionText.emphasis(suggestion, hidden: true, say: english) == ["Food"])
        }
        let subscriptions = NativeAskAISuggestion.subscriptions(amount)
        #expect(NativeAskAISuggestionText.emphasis(subscriptions, hidden: false, say: english) == [figure])
        #expect(NativeAskAISuggestionText.emphasis(subscriptions, hidden: true, say: english).isEmpty)
    }

    @Test func convertedSuggestionsKeepTheirEstimateOnlyWhenVisible() throws {
        let amount = try Money("50", currency: .eur)
        for say in [english, russian] {
            let figure = "≈\u{00A0}" + say.money(amount)
            for suggestion in [
                NativeAskAISuggestion.largest(category: "Food", amount: amount, estimated: true),
                .rose(category: "Food", change: amount, estimated: true),
                .fell(category: "Food", change: amount, estimated: true),
            ] {
                let shown = NativeAskAISuggestionText.question(suggestion, hidden: false, say: say)
                let spoken = NativeAskAISuggestionText.question(suggestion, hidden: false, say: say, spoken: true)
                #expect(shown.contains(figure))
                #expect(spoken.contains(say.spokenMoney(amount, estimated: true)))
                #expect(NativeAskAISuggestionText.emphasis(suggestion, hidden: false, say: say) == ["Food", figure])
                let sent = NativeAskAISuggestionText.sent(suggestion, say: say)
                #expect(!sent.contains("50"))
                #expect(!sent.contains("≈"))
                #expect(NativeAskAISuggestionText.question(suggestion, hidden: true, say: say, spoken: true) == sent)
                #expect(NativeAskAISuggestionText.emphasis(suggestion, hidden: true, say: say) == ["Food"])
            }
        }
    }
}
