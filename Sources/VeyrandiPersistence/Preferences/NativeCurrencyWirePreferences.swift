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

    let format: String
    let reportingCurrency: String?
    let facts: [Fact]
    let revision: UInt64

    init(_ value: NativeCurrencyPreferences) {
        format = "veyrandi-currency"
        reportingCurrency = value.reportingCurrency?.code
        facts = value.facts.map(Fact.init)
        revision = value.revision.rawValue
    }

    func value() throws -> NativeCurrencyPreferences {
        guard format == "veyrandi-currency" else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            reportingCurrency: reportingCurrency.map { try Currency(code: $0) },
            facts: facts.map { try $0.value() }, revision: .init(revision))
    }
}
