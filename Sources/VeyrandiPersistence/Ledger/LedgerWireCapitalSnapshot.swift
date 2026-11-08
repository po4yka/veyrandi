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
    init(_ value: CapitalSnapshot) {
        id = value.id.rawValue; metadata = .init(value.metadata); date = .init(value.date)
        origin = value.origin.rawValue; currency = value.currency.code
        assets = value.assets.map(LedgerWireMoney.init); liabilities = value.liabilities.map(LedgerWireMoney.init)
        netWorth = value.netWorth.map(LedgerWireMoney.init)
    }
    func value() throws -> CapitalSnapshot {
        guard let origin = CapitalSnapshotOrigin(rawValue: origin) else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            id: .init(id), metadata: metadata.value(), date: date.value(), origin: origin,
            currency: .init(code: currency), assets: assets?.value(), liabilities: liabilities?.value(),
            netWorth: netWorth?.value())
    }
}
