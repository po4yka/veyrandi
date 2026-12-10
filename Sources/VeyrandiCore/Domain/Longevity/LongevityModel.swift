public enum LongevityFactor: String, Hashable, Sendable, CaseIterable {
    case smoking
    case alcohol
    case bodyMass
    case activity
}

public struct LongevityProfile: Hashable, Sendable {
    public let country: String
    public let birthYear: Int
    public let choice: LifeTableChoice
    public let source: LifeTableSource
    public let basis: LifeTableBasis
    public let levels: [LongevityFactor: String]

    public init(
        country: String, birthYear: Int, choice: LifeTableChoice, source: LifeTableSource = .unitedNations,
        basis: LifeTableBasis = .period, levels: [LongevityFactor: String] = [:]
    ) {
        self.country = country
        self.birthYear = birthYear
        self.choice = choice
        self.source = source
        self.basis = basis
        self.levels = levels
    }

    public func age(on date: FinancialDate) -> Int {
        let referenceYear = date.year - (date.month < 7 ? 1 : 0)
        let (age, overflow) = referenceYear.subtractingReportingOverflow(birthYear)
        return overflow ? Int.max : age
    }
}

public struct LongevityCalibration: Hashable, Sendable {
    public let method: String
    public let validation: String
    public let coversLimits: Bool

    public init(method: String, validation: String, coversLimits: Bool) throws {
        guard !method.isEmpty, !validation.isEmpty else {
            throw DomainValidationError.invalidValue("calibration method and validation required")
        }
        self.method = method
        self.validation = validation
        self.coversLimits = coversLimits
    }
}

public struct LongevityModel: Hashable, Sendable {
    public static let multiplierLimits: ClosedRange<Double> = 0.5...5

    public let citation: String
    public let population: String
    public let referenceGroup: String
    public let readDate: String
    public let country: String
    public let choice: LifeTableChoice
    public let tableVersion: String
    public let levels: [LongevityFactor: String]
    public let ages: ClosedRange<Int>
    public let multiplier: Double
    public let calibration: LongevityCalibration?

    public init(
        citation: String, population: String, referenceGroup: String, readDate: String, country: String,
        choice: LifeTableChoice, tableVersion: String, levels: [LongevityFactor: String], ages: ClosedRange<Int>,
        multiplier: Double, calibration: LongevityCalibration?
    ) throws {
        guard ![citation, population, referenceGroup, readDate].contains(where: \.isEmpty) else {
            throw DomainValidationError.invalidValue("citation, population, reference group and read date required")
        }
        guard !levels.isEmpty, multiplier.isFinite, multiplier > 0 else {
            throw DomainValidationError.invalidValue("stated levels and a finite positive multiplier required")
        }
        guard ages.lowerBound >= 0, ages.upperBound <= 9999 else {
            throw DomainValidationError.outOfRange("longevity model ages")
        }
        self.citation = citation
        self.population = population
        self.referenceGroup = referenceGroup
        self.readDate = readDate
        self.country = country
        self.choice = choice
        self.tableVersion = tableVersion
        self.levels = levels
        self.ages = ages
        self.multiplier = multiplier
        self.calibration = calibration
    }

    public func isEnabled(for table: LifeTable) -> Bool {
        guard let calibration else { return false }
        guard country == table.country, choice == table.choice, tableVersion == table.version else { return false }
        return calibration.coversLimits || Self.multiplierLimits.contains(multiplier)
    }

    public var limitedMultiplier: Double {
        min(max(multiplier, Self.multiplierLimits.lowerBound), Self.multiplierLimits.upperBound)
    }
}
