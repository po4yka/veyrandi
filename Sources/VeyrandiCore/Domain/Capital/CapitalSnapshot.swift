public import Foundation

public enum CapitalSnapshotOrigin: String, Hashable, Sendable, CaseIterable {
    /// Saved by Veyrandi for the end of a month.
    case monthEnd
    /// Saved by the person.
    case saved
}

/// The Capital figures of one day as they were when they were saved. A snapshot never changes; later records can
/// make it differ from a current calculation, and the difference shows as stale.
public struct CapitalSnapshot: DomainEntity, Hashable, Sendable {
    public static let stableTag = "CapitalSnapshot"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let date: FinancialDate
    public let origin: CapitalSnapshotOrigin
    public let currency: Currency
    /// An unavailable figure stays unavailable; no value is inferred.
    public let assets: Money?
    public let liabilities: Money?
    public let netWorth: Money?

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, date: FinancialDate, origin: CapitalSnapshotOrigin,
        currency: Currency, assets: Money?, liabilities: Money?, netWorth: Money?
    ) throws {
        for value in [assets, liabilities, netWorth].compactMap(\.self) { try value.require(currency: currency) }
        self.id = id; self.metadata = metadata; self.date = date; self.origin = origin; self.currency = currency
        self.assets = assets; self.liabilities = liabilities; self.netWorth = netWorth
    }
}

extension LedgerCommandWorkingRead {
    /// The Capital owners of the read after a command.
    var capitalCatalog: LedgerCapitalCatalog {
        .init(debts: debts, assets: assets, holdings: holdings, noncash: noncash, snapshots: snapshots)
    }

    /// A snapshot is saved once and never changes. A month end has one automatic snapshot.
    mutating func insertCapitalSnapshot(_ value: CapitalSnapshot, at instant: Date) throws {
        guard !snapshots.contains(where: { $0.id == value.id }) else {
            throw DomainValidationError.invalidState("capital snapshot is retained")
        }
        if value.origin == .monthEnd {
            guard !snapshots.contains(where: { $0.origin == .monthEnd && $0.date == value.date }) else {
                throw DomainValidationError.duplicateIdentity
            }
        }
        snapshots.append(
            try .init(
                id: value.id, metadata: rebasedMetadata(value.metadata, previous: nil, at: instant), date: value.date,
                origin: value.origin, currency: value.currency, assets: value.assets, liabilities: value.liabilities,
                netWorth: value.netWorth))
    }
}
