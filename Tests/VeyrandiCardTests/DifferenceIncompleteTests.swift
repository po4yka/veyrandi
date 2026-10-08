import Foundation
import Testing
import VeyrandiUI

private func content(
    income: DifferenceTotals.Side? = nil, expense: DifferenceTotals.Side? = nil,
    missing: DifferenceTotals.MissingRates, locale: Locale = Fixture.english
) throws -> DifferenceCardContent {
    let totals = DifferenceTotals(
        difference: try Fixture.eur("2031.78"), income: income, expense: expense, missingRates: missing
    )
    return DifferenceCardContent(summary: try Fixture.summary(.loaded(totals)), locale: locale)
}

private func expenseMissing(_ count: Int, _ codes: [String] = ["GEL"]) -> DifferenceTotals.MissingRates {
    DifferenceTotals.MissingRates(side: .expense, recordCount: count, currencyCodes: codes)
}

@Suite("Difference card in the Incomplete state")
struct DifferenceIncompleteTests {
    @Test("A complete income and an incomplete expense")
    func incompleteExpense() throws {
        let content = try content(
            income: try Fixture.side("3410.00"), expense: try Fixture.side("1378.22"), missing: expenseMissing(1)
        )
        #expect(content.state == .incomplete)
        #expect(content.hero == .word("Incomplete"))
        #expect(content.text == "You earned €3,410.00. The expense is incomplete: no current rate for 1 record in GEL.")
        #expect(content.chip == nil)
        #expect(content.status == .inProgress)
        #expect(content.action?.intent == .addRate)
        #expect(content.action?.title == "Add rate")
        #expect(content.menu.map(\.intent) == [.openDetail, .showAsList, .hideAmounts])
        #expect(content.accessibilityLabel == "Difference, Incomplete, \(content.period), in progress. \(content.text)")
    }

    @Test(
        "The record count is its own plural phrase",
        arguments: [(1, "1 record in GEL"), (3, "3 records in GEL"), (5, "5 records in GEL")]
    )
    func pluralPhrase(count: Int, phrase: String) throws {
        let content = try content(income: try Fixture.side("3410.00"), missing: expenseMissing(count))
        #expect(content.text.hasSuffix("no current rate for \(phrase)."))
    }

    @Test("Several currencies are counted")
    func severalCurrencies() throws {
        let content = try content(income: try Fixture.side("3410.00"), missing: expenseMissing(4, ["GEL", "TRY"]))
        #expect(content.text.hasSuffix(" The expense is incomplete: no current rate for 4 records in 2 currencies."))
    }

    @Test("An incomplete income and a complete expense")
    func incompleteIncome() throws {
        let missing = DifferenceTotals.MissingRates(side: .income, recordCount: 1, currencyCodes: ["GEL"])
        let content = try content(expense: try Fixture.side("1378.22"), missing: missing)
        #expect(content.text == "You spent €1,378.22. The income is incomplete: no current rate for 1 record in GEL.")
    }

    @Test("Both sides incomplete")
    func bothIncomplete() throws {
        let missing = DifferenceTotals.MissingRates(side: .both, recordCount: 2, currencyCodes: ["GEL"])
        let content = try content(
            income: try Fixture.side("3410.00"), expense: try Fixture.side("1378.22"), missing: missing
        )
        #expect(content.text == "Income and expense are incomplete: no current rate for 2 records in GEL.")
    }

    @Test("An estimated complete side shows Estimate and offers Conversion basis")
    func estimatedCompleteSide() throws {
        let content = try content(income: try Fixture.side("3410.00", estimated: true), missing: expenseMissing(1))
        #expect(content.state == .incomplete)
        #expect(content.text.hasPrefix("You earned an estimated €3,410.00. "))
        #expect(content.status == .estimate)
        #expect(content.menu.map(\.intent) == [.openDetail, .conversionBasis, .showAsList, .hideAmounts])
    }
}
