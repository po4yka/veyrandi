import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeCurrencyWirePreferences: Codable {
    struct Fact: Codable {
        let basis: LedgerWireRate
        let replaces: UUID?
        init(_ value: NativeManualRateFact) {
            basis = .init(value.basis)
            replaces = value.replacesID?.rawValue
        }
        func value() throws -> NativeManualRateFact {
            try .init(basis: basis.value(), replacesID: replaces.map { .init($0) })
        }
    }

    struct Feed: Codable {
        let feed: String
        let rates: [LedgerWireRate]
        let updatedAt: Date?
        let checkedAt: Date?
        init(_ value: NativeRateFeedState) {
            feed = value.feed.rawValue; rates = value.rates.map(LedgerWireRate.init); updatedAt = value.updatedAt
            checkedAt = value.checkedAt
        }
        func value() throws -> NativeRateFeedState {
            guard let source = NativeRateFeed(rawValue: feed) else { throw LedgerPersistenceError.invalidArchive }
            return try .init(
                feed: source, rates: rates.map { try $0.value() }, updatedAt: updatedAt, checkedAt: checkedAt)
        }
    }

    let format: String
    let reportingCurrency: String?
    let facts: [Fact]
    let feed: Feed?
    let revision: UInt64

    init(_ value: NativeCurrencyPreferences, includeFacts: Bool = true) {
        format = "veyrandi-currency"
        reportingCurrency = value.reportingCurrency?.code
        facts = includeFacts ? value.facts.map(Fact.init) : []
        feed = value.feedState.map(Feed.init)
        revision = value.revision.rawValue
    }

    func value(facts storedFacts: [NativeManualRateFact]? = nil) throws -> NativeCurrencyPreferences {
        guard format == "veyrandi-currency" else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            reportingCurrency: reportingCurrency.map { try Currency(code: $0) },
            facts: storedFacts ?? facts.map { try $0.value() }, feedState: feed.map { try $0.value() },
            revision: .init(revision))
    }
}
