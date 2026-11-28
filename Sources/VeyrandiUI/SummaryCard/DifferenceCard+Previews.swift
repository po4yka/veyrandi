import SwiftUI
import VeyrandiCore

private enum PreviewSummary {
    static func make(hidden: Bool = false, incomplete: Bool = false) -> DifferenceSummary? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        guard let start = calendar.date(from: DateComponents(year: 2026, month: 9, day: 1)),
            let end = calendar.date(from: DateComponents(year: 2026, month: 9, day: 24)),
            let difference = Money(exactly: "2031.78", currency: .eur),
            let income = Money(exactly: "3410.00", currency: .eur),
            let expense = Money(exactly: "1378.22", currency: .eur),
            let housing = Money(exactly: "752.50", currency: .eur)
        else { return nil }
        let chip = SummaryChip(
            kind: .category(EntityID(), color: Color(red: 0.49, green: 0.36, blue: 0.26)), name: "Housing",
            glyph: "house")
        let totals = DifferenceTotals(
            difference: difference, income: .init(amount: income), expense: incomplete ? nil : .init(amount: expense),
            largest: incomplete ? [] : [.init(chip: chip, amount: housing)],
            missingRates: incomplete ? .init(side: .expense, recordCount: 1, currencyCodes: ["GEL"]) : nil
        )
        let period = DifferencePeriod(start: start, end: end, calendar: calendar, timing: .inProgress)
        return DifferenceSummary(period: period, currency: .eur, isHidden: hidden, phase: .loaded(totals))
    }
}

#Preview("Lead sheet") {
    if let summary = PreviewSummary.make() {
        DifferenceCard(summary: summary) { _ in }.padding(20)
    }
}

#Preview("Card in the page") {
    if let summary = PreviewSummary.make() {
        DifferenceCard(summary: summary, surface: .page) { _ in }.padding(16)
    }
}

#Preview("Incomplete, hidden, Russian") {
    VStack(spacing: 32) {
        if let incomplete = PreviewSummary.make(incomplete: true), let hidden = PreviewSummary.make(hidden: true) {
            DifferenceCard(summary: incomplete) { _ in }
            DifferenceCard(summary: hidden) { _ in }
        }
        if let summary = PreviewSummary.make() {
            DifferenceCard(summary: summary) { _ in }.environment(\.locale, Locale(identifier: "ru_RU"))
        }
    }
    .padding(20)
}
