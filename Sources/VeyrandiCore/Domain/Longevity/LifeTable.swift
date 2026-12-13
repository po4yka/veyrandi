import Foundation

public enum LifeTableChoice: String, Hashable, Sendable, CaseIterable {
    case female
    case male
    case combined
}

public enum LifeTableSource: String, Hashable, Sendable, CaseIterable {
    case unitedNations = "un"
    case eurostat
    case ons
    case nchs
}

public enum LifeTableBasis: String, Hashable, Sendable, CaseIterable {
    case period
    case cohort
}

public struct LifeTableProjection: Hashable, Sendable {
    public let years: [Int]
    public let probabilities: [[Double]]
    public let openRates: [Double]

    public init(years: [Int], probabilities: [[Double]], openRates: [Double]) throws {
        guard years.count >= 2, years.allSatisfy({ (1...9999).contains($0) }),
            zip(years, years.dropFirst()).allSatisfy({ $0 < $1 }),
            probabilities.count == years.count, openRates.count == years.count,
            let width = probabilities.first?.count, width > 0, probabilities.allSatisfy({ $0.count == width })
        else {
            throw DomainValidationError.invalidValue("increasing projection years with complete single ages required")
        }
        guard probabilities.joined().allSatisfy({ $0 > 0 && $0 < 1 }),
            openRates.allSatisfy({ $0.isFinite && $0 > 0 })
        else {
            throw DomainValidationError.invalidValue(
                "projected probabilities between 0 and 1 and positive rates required")
        }
        self.years = years
        self.probabilities = probabilities
        self.openRates = openRates
    }

    public var openAge: Int { probabilities[0].count }

    public func probability(at age: Int, year: Int) -> Double {
        age < openAge
            ? interpolated(year) { probabilities[$0][age] }
            : 1 - Foundation.exp(-openRate(year: year))
    }

    public func openRate(year: Int) -> Double { interpolated(year) { openRates[$0] } }

    private func interpolated(_ year: Int, _ value: (Int) -> Double) -> Double {
        guard let last = years.last, year > years[0] else { return value(0) }
        guard year < last else { return value(years.count - 1) }
        let high = years.firstIndex { $0 >= year } ?? years.count - 1
        guard years[high] != year else { return value(high) }
        let share = Double(year - years[high - 1]) / Double(years[high] - years[high - 1])
        return Foundation.exp((1 - share) * Foundation.log(value(high - 1)) + share * Foundation.log(value(high)))
    }
}

public struct LifeTableTerms: Hashable, Sendable {
    public let source: String
    public let sourceURL: String
    public let terms: String
    public let termsURL: String
    public let termsRead: String

    public init(source: String, sourceURL: String, terms: String, termsURL: String, termsRead: String) throws {
        guard ![source, sourceURL, terms, termsURL, termsRead].contains(where: \.isEmpty) else {
            throw DomainValidationError.invalidValue("complete life table terms required")
        }
        self.source = source
        self.sourceURL = sourceURL
        self.terms = terms
        self.termsURL = termsURL
        self.termsRead = termsRead
    }
}

public struct LifeTable: Hashable, Sendable {
    public static let maximumEntryAge = 110

    public let country: String
    public let choice: LifeTableChoice
    public let source: LifeTableSource
    public let version: String
    public let referenceYear: Int
    public let probabilities: [Double]
    public let openRate: Double
    public let isModelEstimate: Bool
    public let terms: LifeTableTerms
    public let projection: LifeTableProjection?
    public let retrieved: FinancialDate?

    public init(
        country: String, choice: LifeTableChoice, source: LifeTableSource = .unitedNations, version: String,
        referenceYear: Int,
        probabilities: [Double], openRate: Double?, isModelEstimate: Bool, terms: LifeTableTerms,
        projection: LifeTableProjection? = nil, retrieved: FinancialDate? = nil
    ) throws {
        guard !country.isEmpty, !version.isEmpty, !probabilities.isEmpty else {
            throw DomainValidationError.invalidValue("life table identity and single ages required")
        }
        guard probabilities.allSatisfy({ $0 > 0 && $0 < 1 }) else {
            throw DomainValidationError.invalidValue("death probability between 0 and 1 required")
        }
        guard let openRate, openRate.isFinite, openRate > 0, (1 / openRate).isFinite else {
            throw DomainValidationError.invalidValue("finite positive open-class death rate required")
        }
        guard projection.map({ $0.openAge == probabilities.count }) ?? true else {
            throw DomainValidationError.invalidValue("projection with the open age of the table required")
        }
        self.country = country
        self.choice = choice
        self.source = source
        self.version = version
        self.referenceYear = referenceYear
        self.probabilities = probabilities
        self.openRate = openRate
        self.isModelEstimate = isModelEstimate
        self.terms = terms
        self.projection = projection
        self.retrieved = retrieved
    }

    public var basis: LifeTableBasis { projection == nil ? .period : .cohort }

    public var openAge: Int { probabilities.count }

    public var openProbability: Double { 1 - Foundation.exp(-openRate) }

    public func probability(at age: Int) -> Double {
        age < openAge ? probabilities[age] : openProbability
    }

    public func probability(at age: Int, year: Int) -> Double {
        projection?.probability(at: age, year: year) ?? probability(at: age)
    }

    public func openRate(year: Int) -> Double { projection?.openRate(year: year) ?? openRate }
}
