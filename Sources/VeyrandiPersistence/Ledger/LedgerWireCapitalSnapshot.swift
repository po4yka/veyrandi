import Foundation
import VeyrandiCore

struct LedgerWireCapitalSnapshot: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let date: LedgerWireDay
    let origin: String
    let currency: String
    let assets: LedgerWireMoney?
    let liabilities: LedgerWireMoney?
    let netWorth: LedgerWireMoney?
    let assetsEstimated: Bool
    let liabilitiesEstimated: Bool
    let netWorthEstimated: Bool

    init(_ value: CapitalSnapshot) {
        id = value.id.rawValue; metadata = .init(value.metadata); date = .init(value.date)
        origin = value.origin.rawValue; currency = value.currency.code
        assets = value.assets.map(LedgerWireMoney.init); liabilities = value.liabilities.map(LedgerWireMoney.init)
        netWorth = value.netWorth.map(LedgerWireMoney.init)
        assetsEstimated = value.estimates.assets
        liabilitiesEstimated = value.estimates.liabilities
        netWorthEstimated = value.estimates.netWorth
    }
    func value() throws -> CapitalSnapshot {
        guard let origin = CapitalSnapshotOrigin(rawValue: origin) else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            id: .init(id), metadata: metadata.value(), date: date.value(), origin: origin,
            currency: .init(code: currency), assets: assets?.value(), liabilities: liabilities?.value(),
            netWorth: netWorth?.value(),
            estimates: .init(assets: assetsEstimated, liabilities: liabilitiesEstimated, netWorth: netWorthEstimated))
    }
}
