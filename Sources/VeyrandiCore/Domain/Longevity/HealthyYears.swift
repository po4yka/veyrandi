public enum HealthyYearsGap: Error, Hashable, Sendable {
    case estimate(LongevityGap)
    case noSource
    case ageBelowSource
}

public struct HealthyYearsTable: Hashable, Sendable {
    public let country: String
    public let choice: LifeTableChoice
    public let year: Int
    public let bandStarts: [Int]
    public let prevalence: [Double]
    public let terms: LifeTableTerms

    public init(
        country: String, choice: LifeTableChoice, year: Int, bandStarts: [Int], prevalence: [Double],
        terms: LifeTableTerms
    ) throws {
        guard !country.isEmpty, !bandStarts.isEmpty, bandStarts.count == prevalence.count,
            zip(bandStarts, bandStarts.dropFirst()).allSatisfy({ $0 < $1 })
        else {
            throw DomainValidationError.invalidValue("ascending age bands with one prevalence each required")
        }
        guard prevalence.allSatisfy({ $0.isFinite && (0...1).contains($0) }) else {
            throw DomainValidationError.invalidValue("prevalence between 0 and 1 required")
        }
        self.country = country
        self.choice = choice
        self.year = year
        self.bandStarts = bandStarts
        self.prevalence = prevalence
        self.terms = terms
    }

    public var firstAge: Int { bandStarts[0] }

    public func prevalence(at age: Int) -> Double {
        prevalence[bandStarts.lastIndex { $0 <= age } ?? 0]
    }
}

public struct HealthyYears: Hashable, Sendable {
    public let age: Int
    public let years: Double
    public let table: HealthyYearsTable

    public init(age: Int, years: Double, table: HealthyYearsTable) {
        self.age = age
        self.years = years
        self.table = table
    }
}

public enum HealthyYearsEngine: Sendable {
    public static func remaining(
        profile: LongevityProfile?, lifeTables: [LifeTable], healthyTables: [HealthyYearsTable],
        on date: FinancialDate
    ) -> Result<HealthyYears, HealthyYearsGap> {
        guard let profile else { return .failure(.estimate(.noProfile)) }
        let period = LongevityProfile(
            country: profile.country, birthYear: profile.birthYear, choice: profile.choice, source: profile.source)
        guard let life = LongevityEngine.table(for: period, in: lifeTables)
        else { return .failure(.estimate(.unsupportedCountry)) }
        let age = profile.age(on: date)
        guard (0...LifeTable.maximumEntryAge).contains(age) else { return .failure(.estimate(.ageOutsideTable)) }
        guard let healthy = healthyTables.first(where: { $0.country == profile.country && $0.choice == profile.choice })
        else { return .failure(.noSource) }
        guard age >= healthy.firstAge else { return .failure(.ageBelowSource) }
        return .success(HealthyYears(age: age, years: sullivan(life: life, healthy: healthy, age: age), table: healthy))
    }

    public static func sullivan(life: LifeTable, healthy: HealthyYearsTable, age: Int) -> Double {
        var survivors = 1.0
        var atAge = 1.0
        var healthyYears = 0.0
        for current in 0..<life.openAge {
            if current == age { atAge = survivors }
            let next = survivors * (1 - life.probability(at: current))
            if current >= age { healthyYears += (survivors + next) / 2 * (1 - healthy.prevalence(at: current)) }
            survivors = next
        }
        let openYears = 1 / life.openRate
        guard age < life.openAge else { return openYears * (1 - healthy.prevalence(at: age)) }
        return (healthyYears + survivors * openYears * (1 - healthy.prevalence(at: life.openAge))) / atAge
    }
}
