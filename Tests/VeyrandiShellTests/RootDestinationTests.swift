import Foundation
import Testing

@testable import VeyrandiUI

@Suite("Root destinations")
struct RootDestinationTests {
    @Test("The five destinations come in this order with these raw values")
    func orderAndRawValues() {
        let raw = RootDestination.allCases.map(\.rawValue)
        #expect(raw == ["overview", "transactions", "planning", "capital", "analytics"])
    }

    @Test(
        "Each destination has its English title key",
        arguments: [
            (RootDestination.overview, "Overview"),
            (.transactions, "Transactions"),
            (.planning, "Planning"),
            (.capital, "Capital"),
            (.analytics, "Analytics"),
        ]
    )
    func titleKey(destination: RootDestination, expected: String) {
        #expect(destination.titleKey == expected)
    }

    @Test(
        "Each destination has the English catalog key of its empty-state title",
        arguments: [
            (RootDestination.overview, "Overview is not available yet"),
            (.transactions, "Transactions are not available yet"),
            (.planning, "Planning is not available yet"),
            (.capital, "Capital is not available yet"),
            (.analytics, "Analytics is not available yet"),
        ]
    )
    func emptyTitleKey(destination: RootDestination, expected: String) {
        #expect(destination.emptyTitleKey == expected)
    }

    @Test(
        "Each destination has the tab identifier shell.tab.<name>",
        arguments: [
            (RootDestination.overview, "shell.tab.overview"),
            (.transactions, "shell.tab.transactions"),
            (.planning, "shell.tab.planning"),
            (.capital, "shell.tab.capital"),
            (.analytics, "shell.tab.analytics"),
        ]
    )
    func tabIdentifier(destination: RootDestination, expected: String) {
        #expect(destination.accessibilityIdentifier == expected)
    }

    @Test(
        "Each destination has its symbol, and Capital uses the symbol of the iOS 26 floor",
        arguments: [
            (RootDestination.overview, "square.grid.2x2"),
            (.transactions, "list.bullet.rectangle"),
            (.planning, "calendar.badge.clock"),
            (.capital, "building.columns"),
            (.analytics, "chart.bar.xaxis"),
        ]
    )
    func symbol(destination: RootDestination, expected: String) {
        #expect(destination.symbolName == expected)
    }

    @Test("No two destinations share a symbol")
    func symbolsAreDistinct() {
        let symbols = Set(RootDestination.allCases.map(\.symbolName))
        #expect(symbols.count == RootDestination.allCases.count)
    }

    @Test(
        "Each destination has its context command",
        arguments: [
            (RootDestination.overview, ContextCommand.amounts),
            (.transactions, .search),
            (.planning, .amounts),
            (.capital, .amounts),
            (.analytics, .askAI),
        ]
    )
    func contextCommand(destination: RootDestination, expected: ContextCommand) {
        #expect(destination.contextCommand == expected)
    }

    @Test(
        "Each command has the title key of the action that its next activation performs",
        arguments: [
            (ContextCommand.amounts, false, "Hide amounts"),
            (.amounts, true, "Show amounts"),
            (.search, false, "Search"),
            (.search, true, "Search"),
            (.askAI, false, "Ask AI"),
            (.askAI, true, "Ask AI"),
        ]
    )
    func commandTitleKey(command: ContextCommand, amountsHidden: Bool, expected: String) {
        #expect(command.titleKey(amountsHidden: amountsHidden) == expected)
    }

    @Test(
        "Each command has the symbol of the action that its next activation performs",
        arguments: [
            (ContextCommand.amounts, false, "eye.slash"),
            (.amounts, true, "eye"),
            (.search, false, "magnifyingglass"),
            (.search, true, "magnifyingglass"),
            (.askAI, false, "sparkles"),
            (.askAI, true, "sparkles"),
        ]
    )
    func commandSymbol(command: ContextCommand, amountsHidden: Bool, expected: String) {
        #expect(command.symbolName(amountsHidden: amountsHidden) == expected)
    }

    @Test(
        "Each command has a language-independent identifier",
        arguments: [
            (ContextCommand.amounts, "shell.toolbar.amounts"),
            (.search, "shell.toolbar.search"),
            (.askAI, "shell.toolbar.askAI"),
        ]
    )
    func commandIdentifier(command: ContextCommand, expected: String) {
        #expect(command.accessibilityIdentifier == expected)
    }

    @Test("A destination survives a Codable round trip")
    func codableRoundTrip() throws {
        let data = try JSONEncoder().encode(RootDestination.allCases)
        #expect(try JSONDecoder().decode([RootDestination].self, from: data) == RootDestination.allCases)
    }
}
