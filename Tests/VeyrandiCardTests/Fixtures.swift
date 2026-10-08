import Foundation
import SwiftUI
import VeyrandiCore
import VeyrandiUI

struct FixtureError: Error {}

/// Synthetic values for the summary card tests. Money stays in canonical decimal strings.
enum Fixture {
    static let euro = Currency.eur
    static let english = Locale(identifier: "en_GB")
    static let russian = Locale(identifier: "ru_RU")
    static let housingID = EntityID<VeyrandiCore.Category>()
    static let groceriesID = EntityID<VeyrandiCore.Category>()
    static let housing = SummaryChip(
        kind: .category(housingID, color: Color(red: 0.49, green: 0.36, blue: 0.26)), name: "Housing", glyph: "house"
    )
    static let groceries = SummaryChip(
        kind: .category(groceriesID, color: Color(red: 0, green: 0.52, blue: 0.46)), name: "Groceries",
        glyph: "shopping-basket"
    )

    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }

    static func eur(_ amount: String) throws -> Money {
        try Money(amount, currency: euro)
    }

    static func day(_ year: Int, _ month: Int, _ day: Int) throws -> Date {
        guard let date = calendar.date(from: DateComponents(year: year, month: month, day: day)) else {
            throw FixtureError()
        }
        return date
    }

    /// 1–24 Sep 2026.
    static func september(_ timing: DifferencePeriod.Timing = .inProgress) throws -> DifferencePeriod {
        DifferencePeriod(start: try day(2026, 9, 1), end: try day(2026, 9, 24), calendar: calendar, timing: timing)
    }

    static func side(_ amount: String, estimated: Bool = false) throws -> DifferenceTotals.Side {
        DifferenceTotals.Side(amount: try eur(amount), isEstimated: estimated)
    }

    /// Income 3410.00, expense 1378.22, Difference +2031.78, and Housing 752.50 as the largest share.
    static func referenceTotals(
        income: DifferenceTotals.Side? = nil, expense: DifferenceTotals.Side? = nil
    ) throws -> DifferenceTotals {
        DifferenceTotals(
            difference: try eur("2031.78"), income: try income ?? side("3410.00"),
            expense: try expense ?? side("1378.22"),
            largest: [DifferenceTotals.Share(chip: housing, amount: try eur("752.50"))]
        )
    }

    static func summary(
        _ phase: DifferenceSummary.Phase, period: DifferencePeriod? = nil, hidden: Bool = false
    ) throws -> DifferenceSummary {
        DifferenceSummary(period: try period ?? september(), currency: euro, isHidden: hidden, phase: phase)
    }
}
