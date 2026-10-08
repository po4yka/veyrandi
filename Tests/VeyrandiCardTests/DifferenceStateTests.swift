import Testing
import VeyrandiUI

private func october() throws -> DifferencePeriod {
    DifferencePeriod(
        start: try Fixture.day(2026, 10, 1), end: try Fixture.day(2026, 10, 31), calendar: Fixture.calendar,
        timing: .future
    )
}

private func noRecords() throws -> DifferenceTotals {
    DifferenceTotals(difference: try Fixture.eur("0.00"), income: nil, expense: nil)
}

private let standardMenu: [DifferenceCardIntent] = [.openDetail, .showAsList, .hideAmounts]

@Suite("Difference card states without a figure")
struct DifferenceStateTests {
    @Test("Empty names the period and offers Add transaction")
    func empty() throws {
        let content = DifferenceCardContent(summary: try Fixture.summary(.loaded(noRecords())), locale: Fixture.english)
        #expect(content.state == .empty)
        #expect(content.hero == .word("No records"))
        #expect(content.text == "No records for \(content.period). Add a transaction or import a statement.")
        #expect(content.status == nil)
        #expect(content.caption == "Difference\u{00A0}· \(content.period)")
        #expect(content.action?.intent == .addTransaction)
        #expect(content.action?.title == "Add transaction")
        #expect(content.menu.map(\.intent) == standardMenu)
        #expect(content.accessibilityLabel == "Difference, No records, \(content.period). \(content.text)")
    }

    @Test("A future month without records shows No records and points to Planning")
    func future() throws {
        let summary = try Fixture.summary(.loaded(noRecords()), period: october())
        let content = DifferenceCardContent(summary: summary, locale: Fixture.english)
        #expect(content.state == .future)
        #expect(content.hero == .word("No records"))
        #expect(content.period.hasPrefix("Oct") && content.period.hasSuffix("2026"))
        #expect(content.text == "October has no records yet. Planned payments are on Planning.")
        #expect(content.caption == "Difference\u{00A0}· \(content.period)")
        #expect(content.action == nil)
        #expect(content.menu.map(\.intent) == standardMenu)
    }

    @Test("A future month with a record shows the Values state")
    func futureWithRecords() throws {
        let summary = try Fixture.summary(.loaded(Fixture.referenceTotals()), period: october())
        #expect(DifferenceCardContent(summary: summary, locale: Fixture.english).state == .values)
    }

    @Test("A load failure shows Unavailable and offers Retry, with no status")
    func error() throws {
        let content = DifferenceCardContent(summary: try Fixture.summary(.failed), locale: Fixture.english)
        #expect(content.state == .error)
        #expect(content.hero == .word("Unavailable"))
        #expect(content.text == "Records for \(content.period) could not be loaded. Your saved records are unchanged.")
        #expect(content.status == nil)
        #expect(content.action?.intent == .retry)
        #expect(content.action?.title == "Retry")
        #expect(content.menu.map(\.intent) == standardMenu)
        #expect(content.accessibilityLabel == "Difference, Unavailable, \(content.period). \(content.text)")
    }

    @Test("Loading shows placeholders and names the period for VoiceOver")
    func loading() throws {
        let content = DifferenceCardContent(summary: try Fixture.summary(.loading), locale: Fixture.english)
        #expect(content.state == .loading)
        #expect(content.hero == .placeholder)
        #expect(!content.period.isEmpty)
        #expect(content.accessibilityLabel == "Difference, Loading, \(content.period).")
        #expect(content.action == nil)
        #expect(content.menu.map(\.intent) == standardMenu)
    }

    @Test("Loading wins over a future month")
    func precedence() throws {
        let summary = try Fixture.summary(.loading, period: october())
        #expect(DifferenceCardContent(summary: summary, locale: Fixture.english).state == .loading)
    }
}
