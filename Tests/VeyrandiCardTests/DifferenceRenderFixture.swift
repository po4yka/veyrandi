#if os(macOS)
    import Foundation
    import SwiftUI
    import VeyrandiUI

    struct DifferenceRenderFixture {
        let summary: DifferenceSummary
        let locale: Locale
        let dynamicType: DynamicTypeSize
        let surface: DifferenceCardSurface
        let scheme: ColorScheme
        let expected: [String]
        let forbidden: [String]

        static let names = [
            "positive", "negative", "hidden", "incomplete", "multicurrency", "russian", "large", "estimateDark",
            "empty", "error",
        ]

        static func make(_ name: String) throws -> Self {
            let phase = try phase(for: name)
            var locale = Fixture.english
            var dynamicType = DynamicTypeSize.large
            var surface = DifferenceCardSurface.lead
            var scheme = ColorScheme.light
            var expected = ["+€2,031.78", "You earned", "€3,410.00", "spent", "€1,378.22", "Housing", "€752.50"]
            var forbidden: [String] = []
            switch name {
            case "negative":
                expected = ["-€412.33", "You earned", "€965.89", "spent", "€1,378.22"]
            case "hidden":
                expected = ["Cash flow", "Amounts are hidden"]
                forbidden = ["2,031.78", "3,410.00", "1,378.22", "752.50", "Housing", "earned", "spent"]
            case "incomplete", "multicurrency":
                let many = name == "multicurrency"
                expected = [
                    "Incomplete", "You earned", "€3,410.00", "expense is incomplete", "Add rate",
                    many ? "4 records in 2 currencies" : "1 record in GEL",
                ]
                forbidden = ["2,031.78", "Housing", "752.50"]
            case "russian":
                locale = Fixture.russian
                expected = ["+2 031,78", "Вы получили", "3 410,00", "потратили", "1 378,22", "Housing", "752,50"]
            case "large":
                dynamicType = .accessibility3
                expected = [
                    "+€2,031.78", "€3,410.00", "€1,378.22", "Household utilities and home insurance", "€752.50",
                ]
            case "estimateDark":
                surface = .page; scheme = .dark
                expected = ["Cash flow", "+€2,031.78", "Estimate", "estimated", "€1,378.22", "Housing", "€752.50"]
            case "empty":
                expected = ["No records", "Add a transaction or import a statement", "Add transaction"]
            case "error":
                expected = ["Unavailable", "could not be loaded", "Your saved records are unchanged", "Retry"]
            default: break
            }
            return .init(
                summary: try Fixture.summary(phase, hidden: name == "hidden"), locale: locale,
                dynamicType: dynamicType, surface: surface, scheme: scheme, expected: expected, forbidden: forbidden)
        }
        private static func phase(for name: String) throws -> DifferenceSummary.Phase {
            switch name {
            case "negative":
                return .loaded(
                    .init(
                        difference: try Fixture.eur("-412.33"), income: try Fixture.side("965.89"),
                        expense: try Fixture.side("1378.22")))
            case "incomplete", "multicurrency":
                let many = name == "multicurrency"
                return .loaded(
                    .init(
                        difference: try Fixture.eur("2031.78"), income: try Fixture.side("3410.00"),
                        expense: nil,
                        missingRates: .init(
                            side: .expense, recordCount: many ? 4 : 1,
                            currencyCodes: many ? ["GEL", "TRY"] : ["GEL"])))
            case "large":
                let chip = SummaryChip(
                    kind: .category(Fixture.housingID, color: .brown),
                    name: "Household utilities and home insurance", glyph: "house")
                return .loaded(
                    .init(
                        difference: try Fixture.eur("2031.78"), income: try Fixture.side("3410.00"),
                        expense: try Fixture.side("1378.22"),
                        largest: [.init(chip: chip, amount: try Fixture.eur("752.50"))]))
            case "estimateDark":
                return .loaded(try Fixture.referenceTotals(expense: Fixture.side("1378.22", estimated: true)))
            case "empty": return .loaded(.init(difference: try Fixture.eur("0"), income: nil, expense: nil))
            case "error": return .failed
            default: return .loaded(try Fixture.referenceTotals())
            }
        }
    }
#endif
