#if DEBUG
    import SwiftUI
    import VeyrandiCore

    private enum PreviewSummary {
        static func make(hidden: Bool = false, incomplete: Bool = false) throws -> DifferenceSummary {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = .gmt
            guard let start = calendar.date(from: DateComponents(year: 2026, month: 9, day: 1)),
                let end = calendar.date(from: DateComponents(year: 2026, month: 9, day: 24))
            else { throw DomainValidationError.invalidValue("preview date") }
            let difference = try Money("2031.78", currency: .eur)
            let income = try Money("3410.00", currency: .eur)
            let expense = try Money("1378.22", currency: .eur)
            let housing = try Money("752.50", currency: .eur)
            let chip = SummaryChip(
                kind: .category(EntityID(), color: Color(red: 0.49, green: 0.36, blue: 0.26)), name: "Housing",
                glyph: "house")
            let totals = DifferenceTotals(
                difference: difference, income: .init(amount: income),
                expense: incomplete ? nil : .init(amount: expense),
                largest: incomplete ? [] : [.init(chip: chip, amount: housing)],
                missingRates: incomplete ? .init(side: .expense, recordCount: 1, currencyCodes: ["GEL"]) : nil
            )
            let period = DifferencePeriod(start: start, end: end, calendar: calendar, timing: .inProgress)
            return DifferenceSummary(period: period, currency: .eur, isHidden: hidden, phase: .loaded(totals))
        }
    }

    extension PreviewSummary {
        static func standard() throws -> DifferenceSummary { try make() }

        static func variants() throws -> (DifferenceSummary, DifferenceSummary, DifferenceSummary) {
            (try make(incomplete: true), try make(hidden: true), try make())
        }
    }

    #Preview("Lead sheet") {
        NativePreviewFixture(PreviewSummary.standard) { summary in
            DifferenceCard(summary: summary) { _ in }.padding(20)
        }
    }

    #Preview("Card in the page") {
        NativePreviewFixture(PreviewSummary.standard) { summary in
            DifferenceCard(summary: summary, surface: .page) { _ in }.padding(16)
        }
    }

    #Preview("Incomplete, hidden, Russian") {
        NativePreviewFixture(PreviewSummary.variants) { incomplete, hidden, summary in
            VStack(spacing: 32) {
                DifferenceCard(summary: incomplete) { _ in }
                DifferenceCard(summary: hidden) { _ in }
                DifferenceCard(summary: summary) { _ in }.environment(\.locale, Locale(identifier: "ru_RU"))
            }
            .padding(20)
        }
    }
#endif
