public import Foundation
public import VeyrandiApplication
public import VeyrandiCore

public enum DifferenceCardIntent: Hashable, Sendable {
    case openDetail
    case openCategory(EntityID<VeyrandiCore.Category>?)
    case conversionBasis
    case showAsList
    case hideAmounts
    case showAmounts
    case addTransaction
    case addRate
    case retry
}

public enum DifferenceSentence: Hashable, Sendable {
    case flow(income: DifferenceTotals.Side?, expense: DifferenceTotals.Side?)
    case largest(SummaryChip, Money, estimated: Bool)
    case tie(String, String, Money, estimated: Bool)
    case tieCount(Int, Money, estimated: Bool)
    case lifeFlow(income: NativeLifeTimeValue?, expense: NativeLifeTimeValue?, estimated: [Bool])
    case lifeLargest(SummaryChip, NativeLifeTimeValue, estimated: Bool)
    case lifeTie(String, String, NativeLifeTimeValue, estimated: Bool)
    case lifeTieCount(Int, NativeLifeTimeValue, estimated: Bool)
    case reflection
    case lifeSide(NativeLifeTimeValue, income: Bool, estimated: Bool)
    case earned(DifferenceTotals.Side)
    case spent(DifferenceTotals.Side)
    case incomplete(DifferenceTotals.MissingRates)
    case empty(period: String)
    case future(month: String)
    case error
    case hidden
}

public struct DifferenceCardContent: Hashable, Sendable {
    public enum State: Hashable, Sendable { case values, estimate, incomplete, empty, future, error, loading }

    public enum Hero: Hashable, Sendable {
        case value(Money)
        case time(NativeLifeTimeValue)
        case hidden(Currency)
        case word(String)
        case placeholder
    }

    public enum Status: Hashable, Sendable { case inProgress, estimate }

    public enum Glyph: Hashable, Sendable {
        case system(String)
        case bundled(String)
    }

    public struct Action: Hashable, Sendable {
        public let intent: DifferenceCardIntent
        public let title: String
        public let glyph: Glyph
    }

    public let locale: Locale
    public let state: State
    public let hero: Hero
    public let period: String
    public let status: Status?
    public let caption: String
    public let sentences: [DifferenceSentence]
    public let text: String
    public let chip: SummaryChip?
    public let chipTrailing: String
    public let action: Action?
    public let menu: [Action]
    let accessibilityHeading: String
    public let accessibilityLabel: String

    public init(summary: DifferenceSummary, locale: Locale) {
        let assembly = Assembly(summary: summary, locale: locale)
        self.locale = locale
        state = assembly.state
        hero = assembly.hero
        period = assembly.period
        status = assembly.status
        caption = assembly.caption
        sentences = assembly.sentences
        text = assembly.text
        chip = assembly.chip
        chipTrailing = assembly.chipTrailing
        action = assembly.action
        menu = assembly.menu
        accessibilityHeading = assembly.accessibilityHeading
        accessibilityLabel = assembly.accessibilityLabel
    }
}
