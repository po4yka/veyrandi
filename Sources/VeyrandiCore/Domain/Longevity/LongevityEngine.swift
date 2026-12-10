import Foundation

public enum LongevityGap: Error, Hashable, Sendable {
    case noProfile
    case unsupportedCountry
    case ageOutsideTable
}

public struct LongevityEstimate: Hashable, Sendable {
    public let age: Int
    public let lowYears: Int
    public let medianYears: Int
    public let highYears: Int
    public let table: LifeTable
    public let models: [LongevityModel]
    public let unadjustedAges: [Int]
    public let limitApplied: Bool
    public let extensionAge: Int?
}

public enum LongevityEngine: Sendable {
    public static func sources(for country: String, tables: [LifeTable]) -> [LifeTableSource] {
        LifeTableSource.allCases.filter { source in tables.contains { $0.country == country && $0.source == source } }
    }

    public static func choices(
        for country: String, source: LifeTableSource = .unitedNations, tables: [LifeTable]
    ) -> [LifeTableChoice] {
        LifeTableChoice.allCases.filter { choice in
            tables.contains { $0.country == country && $0.source == source && $0.choice == choice }
        }
    }

    public static func bases(
        for country: String, source: LifeTableSource, choice: LifeTableChoice, tables: [LifeTable]
    ) -> [LifeTableBasis] {
        LifeTableBasis.allCases.filter { basis in
            tables.contains { $0.country == country && $0.source == source && $0.choice == choice && $0.basis == basis }
        }
    }

    public static func table(for profile: LongevityProfile, in tables: [LifeTable]) -> LifeTable? {
        tables.first {
            $0.country == profile.country && $0.choice == profile.choice && $0.source == profile.source
                && $0.basis == profile.basis
        }
    }

    public static func offeredLevels(
        table: LifeTable, models: [LongevityModel]
    ) -> [LongevityFactor: Set<String>] {
        var offered: [LongevityFactor: Set<String>] = [:]
        for model in models where model.isEnabled(for: table) && model.levels.count == 1 {
            for (factor, level) in model.levels { offered[factor, default: []].insert(level) }
        }
        return offered
    }

    public static func adjusted(_ probability: Double, multiplier: Double) -> Double {
        multiplier == 1 ? probability : 1 - Foundation.pow(1 - probability, multiplier)
    }

    public static func estimate(
        profile: LongevityProfile?, tables: [LifeTable], models: [LongevityModel], on date: FinancialDate
    ) -> Result<LongevityEstimate, LongevityGap> {
        guard let profile else { return .failure(.noProfile) }
        guard let table = table(for: profile, in: tables) else { return .failure(.unsupportedCountry) }
        let age = profile.age(on: date)
        guard (0...LifeTable.maximumEntryAge).contains(age) else { return .failure(.ageOutsideTable) }
        let matching = models.filter { $0.isEnabled(for: table) && $0.levels == profile.levels }
        let survival = Survival(table: table, models: matching, stated: !profile.levels.isEmpty, year: date.year)
        guard let estimate = survival.estimate(from: age) else { return .failure(.ageOutsideTable) }
        return .success(estimate)
    }
}

private struct Survival {
    static let thresholds = [0.9, 0.5, 0.1]

    let table: LifeTable
    let models: [LongevityModel]
    let stated: Bool
    let year: Int

    func estimate(from age: Int) -> LongevityEstimate? {
        var alive = 1.0
        var years: [Int?] = [nil, nil, nil]
        var used: [LongevityModel] = []
        var unadjusted: [Int] = []
        var limited = false
        var current = age
        let lastModelAge = models.map(\.ages.upperBound).max() ?? age - 1
        let lastProjectedAge = table.projection?.years.last.map { age + $0 - year } ?? age - 1
        while current < table.openAge || current <= lastModelAge || current < lastProjectedAge {
            let population = table.probability(at: current, year: year + current - age)
            if let model = models.first(where: { $0.ages.contains(current) }) {
                alive *= 1 - LongevityEngine.adjusted(population, multiplier: model.limitedMultiplier)
                limited = limited || model.limitedMultiplier != model.multiplier
                if !used.contains(model) { used.append(model) }
            } else {
                alive *= 1 - population
                if stated { unadjusted.append(current) }
            }
            current += 1
            for index in years.indices where years[index] == nil && alive <= Self.thresholds[index] {
                years[index] = current - age
            }
            if !years.contains(nil) { break }
        }
        let rate = table.openRate(year: year + current - age)
        var reached: [Int] = []
        for (index, value) in years.enumerated() {
            if let value {
                reached.append(value)
            } else {
                let tail = (Foundation.log(alive / Self.thresholds[index]) / rate).rounded(.up)
                guard let count = Int(exactly: tail), (0...9999).contains(count) else { return nil }
                reached.append(current - age + count)
            }
        }
        let last = age + reached[2] - 1
        if stated, years.contains(nil), last >= current { unadjusted.append(contentsOf: current...last) }
        return LongevityEstimate(
            age: age, lowYears: reached[0], medianYears: reached[1], highYears: reached[2], table: table, models: used,
            unadjustedAges: unadjusted, limitApplied: limited,
            extensionAge: last >= table.openAge ? table.openAge : nil)
    }
}
