public import Foundation
public import VeyrandiCore

/// A request that the Difference card returns to its owner. The card does not navigate or change data.
public enum DifferenceCardIntent: Hashable, Sendable {
    case openDetail
    /// Nil opens the Uncategorized records.
    case openCategory(EntityID<VeyrandiCore.Category>?)
    case conversionBasis
    case showAsList
    case hideAmounts
    case showAmounts
    case addTransaction
    case addRate
    case retry
}

/// One sentence of the summary text. Each case is one localized string with typed placeholders.
public enum DifferenceSentence: Hashable, Sendable {
    case flow(income: DifferenceTotals.Side?, expense: DifferenceTotals.Side?)
    case largest(SummaryChip, Money)
    case tie(String, String, Money)
    case tieCount(Int, Money)
    case earned(DifferenceTotals.Side)
    case spent(DifferenceTotals.Side)
    case incomplete(DifferenceTotals.MissingRates)
    case empty(period: String)
    case future(month: String)
    case error(period: String)
    case hidden(period: String)
}

/// What the Difference card shows for one summary and locale. The views only render this value.
public struct DifferenceCardContent: Hashable, Sendable {
    public enum State: Hashable, Sendable { case values, estimate, incomplete, empty, future, error, loading }

    public enum Hero: Hashable, Sendable {
        case value(Money)
        case hidden(Currency)
        case word(String)
        case placeholder
    }

    public enum Status: Hashable, Sendable { case inProgress, estimate }

    /// A system symbol or a custom symbol from the `VeyrandiUI` asset catalog.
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
    /// The resolved summary text, as VoiceOver reads it.
    public let text: String
    public let chip: SummaryChip?
    /// The punctuation that follows the chip in the resolved text.
    public let chipTrailing: String
    public let action: Action?
    public let menu: [Action]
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
        accessibilityLabel = assembly.accessibilityLabel
    }
}
