import Foundation
import VeyrandiApplication
import VeyrandiCore

extension Localizer {
    func dayCount(_ days: Int) -> (shown: String, spoken: String) {
        let grouped = days.formatted(.number.locale(locale))
        let counted = self("\(days) days").replacingOccurrences(of: String(days), with: grouped)
        return (self("life.approx \(counted)"), self("life.about \(counted)"))
    }

    func years(_ count: Int) -> String { self("life.years \(count)") }

    func yearRange(_ estimate: LongevityEstimate) -> String {
        self("life.yearRange \(estimate.lowYears) \(estimate.highYears)")
    }

    func countRange(_ count: NativeLongevityCount) -> String {
        let date = Calendar(identifier: .gregorian).date(
            from: DateComponents(year: count.calculated.year, month: count.calculated.month, day: count.calculated.day))
        let day = date?.formatted(.dateTime.day().month().year().shown(in: locale)) ?? ""
        return self("life.countRange \(count.lowYears) \(count.highYears) \(day)")
    }

    func groupRange(_ count: NativeLongevityCount) -> String {
        let date = Calendar(identifier: .gregorian).date(
            from: DateComponents(year: count.calculated.year, month: count.calculated.month, day: count.calculated.day))
        let day = date?.formatted(.dateTime.day().month().year().shown(in: locale)) ?? ""
        return self("life.groupRange \(day)")
    }

    func day(_ date: FinancialDate) -> String {
        Calendar(identifier: .gregorian).date(from: DateComponents(year: date.year, month: date.month, day: date.day))?
            .formatted(.dateTime.day().month().year().shown(in: locale)) ?? ""
    }

    func country(_ code: String) -> String { locale.localizedString(forRegionCode: code) ?? code }

    func tableChoice(_ choice: LifeTableChoice) -> String {
        switch choice {
        case .female: self("life.table.female")
        case .male: self("life.table.male")
        case .combined: self("life.table.combined")
        }
    }

    func tableSource(_ source: LifeTableSource) -> String {
        switch source {
        case .unitedNations: self("life.source.un")
        case .eurostat: "Eurostat"
        case .ons: "ONS"
        case .nchs: "CDC NCHS"
        }
    }

    func tableBasis(_ basis: LifeTableBasis) -> String {
        switch basis {
        case .period: self("life.basis.period")
        case .cohort: self("life.basis.cohort")
        }
    }

    func estimateGroup(_ estimate: LongevityEstimate) -> String {
        let place = country(estimate.table.country)
        switch estimate.table.choice {
        case .female: return self("life.group.female \(place) \(estimate.age)")
        case .male: return self("life.group.male \(place) \(estimate.age)")
        case .combined: return self("life.group.combined \(place) \(estimate.age)")
        }
    }

    func lifeSharePoint(_ percent: ExactDecimal) -> String {
        let digits = percent.canonicalString.split(separator: ".").dropFirst().first?.count ?? 0
        let style = Decimal.FormatStyle.Percent.percent.locale(locale).precision(.fractionLength(digits))
        return self("life.about \((percent.decimalValue / 100).formatted(style))")
    }

    func lifeShare(_ percent: ClosedRange<ExactDecimal>) -> String {
        let digits = percent.lowerBound.canonicalString.split(separator: ".").dropFirst().first?.count ?? 0
        let style = Decimal.FormatStyle.Percent.percent.locale(locale).precision(.fractionLength(digits))
        let low = (percent.lowerBound.decimalValue / 100).formatted(style)
        let high = (percent.upperBound.decimalValue / 100).formatted(style)
        return self("life.shareRange \(low) \(high)")
    }
}
