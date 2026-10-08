import Testing
import VeyrandiUI

enum SideKind: Sendable, CustomStringConvertible {
    case exact, estimated, none

    var description: String {
        switch self {
        case .exact: "exact"
        case .estimated: "estimated"
        case .none: "none"
        }
    }
}

private func side(_ kind: SideKind, _ amount: String) throws -> DifferenceTotals.Side? {
    switch kind {
    case .exact: try Fixture.side(amount)
    case .estimated: try Fixture.side(amount, estimated: true)
    case .none: nil
    }
}

private func content(income: SideKind, expense: SideKind) throws -> DifferenceCardContent {
    let expenseSide = try side(expense, "1378.22")
    let totals = DifferenceTotals(
        difference: try Fixture.eur("2031.78"), income: try side(income, "3410.00"), expense: expenseSide,
        largest: expenseSide == nil
            ? [] : [DifferenceTotals.Share(chip: Fixture.housing, amount: try Fixture.eur("752.50"))]
    )
    return DifferenceCardContent(summary: try Fixture.summary(.loaded(totals)), locale: Fixture.english)
}

@Suite("Difference card income and expense forms")
struct DifferenceFlowTests {
    @Test(
        "The first sentence marks each estimated side",
        arguments: [
            (SideKind.exact, SideKind.exact, "You earned €3,410.00 and spent €1,378.22."),
            (.exact, .estimated, "You earned €3,410.00 and spent an estimated €1,378.22."),
            (.estimated, .exact, "You earned an estimated €3,410.00 and spent €1,378.22."),
            (.estimated, .estimated, "You earned an estimated €3,410.00 and spent an estimated €1,378.22."),
            (.exact, .none, "You earned €3,410.00 and recorded no expense."),
            (.estimated, .none, "You earned an estimated €3,410.00 and recorded no expense."),
            (.none, .exact, "You recorded no income and spent €1,378.22."),
            (.none, .estimated, "You recorded no income and spent an estimated €1,378.22."),
        ]
    )
    func firstSentence(income: SideKind, expense: SideKind, expected: String) throws {
        #expect(try content(income: income, expense: expense).text.hasPrefix(expected))
    }

    @Test("Income only has no second sentence and no chip")
    func incomeOnly() throws {
        let content = try content(income: .exact, expense: .none)
        #expect(content.state == .values)
        #expect(content.text == "You earned €3,410.00 and recorded no expense.")
        #expect(content.chip == nil)
        #expect(content.menu.map(\.intent) == [.openDetail, .showAsList, .hideAmounts])
    }

    @Test("An estimated side gives the Estimate state, the caption word, and Conversion basis")
    func estimate() throws {
        let content = try content(income: .exact, expense: .estimated)
        #expect(content.state == .estimate)
        #expect(content.status == .estimate)
        #expect(content.caption == "Difference\u{00A0}· \(content.period)\u{00A0}· Estimate")
        #expect(
            content.menu.map(\.intent) == [
                .openDetail, .openCategory(Fixture.housingID), .conversionBasis, .showAsList, .hideAmounts,
            ]
        )
        #expect(content.menu.map(\.title).contains("Conversion basis"))
        #expect(content.accessibilityLabel.hasPrefix("Difference, +€2,031.78, \(content.period), Estimate. "))
    }
}
