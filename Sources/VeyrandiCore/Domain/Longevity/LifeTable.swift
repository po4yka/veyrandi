import Foundation

public enum LifeTableChoice: String, Hashable, Sendable, CaseIterable {
    case female
    case male
    case combined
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
    public let version: String
    public let referenceYear: Int
    public let probabilities: [Double]
    public let openRate: Double
    public let isModelEstimate: Bool
    public let terms: LifeTableTerms

    public init(
        country: String, choice: LifeTableChoice, version: String, referenceYear: Int, probabilities: [Double],
        openRate: Double?, isModelEstimate: Bool, terms: LifeTableTerms
    ) throws {
        guard !country.isEmpty, !version.isEmpty, !probabilities.isEmpty else {
            throw DomainValidationError.invalidValue("life table identity and single ages required")
        }
        guard probabilities.allSatisfy({ $0 > 0 && $0 < 1 }) else {
            throw DomainValidationError.invalidValue("death probability between 0 and 1 required")
        }
        guard let openRate, openRate.isFinite, openRate > 0 else {
            throw DomainValidationError.invalidValue("finite positive open-class death rate required")
        }
        self.country = country
        self.choice = choice
        self.version = version
        self.referenceYear = referenceYear
        self.probabilities = probabilities
        self.openRate = openRate
        self.isModelEstimate = isModelEstimate
        self.terms = terms
    }

    public var openAge: Int { probabilities.count }

    public var openProbability: Double { 1 - Foundation.exp(-openRate) }

    public func probability(at age: Int) -> Double {
        age < openAge ? probabilities[age] : openProbability
    }
}
