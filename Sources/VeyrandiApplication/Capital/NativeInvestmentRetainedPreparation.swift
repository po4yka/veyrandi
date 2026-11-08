import Foundation
public import VeyrandiCore

/// Reconstructs display facts from the exact retained intent. It grants no execution authority.
public enum NativeInvestmentRetainedPreparation {
    public static func opening(
        _ retained: NativeReviewedLedgerCommand, read: FinancialEngineRead
    ) throws -> NativeInvestmentOpeningPrepared {
        try requireCurrent(retained, read: read)
        guard case .reviewedInvestmentOpening(let review) = retained.command.operations[0] else {
            throw DomainValidationError.invalidState("retained investment operation")
        }
        try requireRevision(retained, position: review.source.position)
        let projection = try InvestmentOpeningProjection.evaluate(review, read: read, at: retained.preparedAt)
        guard let asset = read.ledger.capital.assets.first(where: { $0.asset.id == review.source.position.asset.id })
        else { throw DomainValidationError.missingReference("investment asset") }
        return .init(
            asset: asset,
            account: review.account.flatMap { reference in read.ledger.accounts.first { $0.id == reference.id } },
            review: review, projection: projection, command: retained.command, expectedBasis: retained.basis)
    }
    public static func trade(
        _ retained: NativeReviewedLedgerCommand, read: FinancialEngineRead
    ) throws -> NativeInvestmentTradePrepared {
        try requireCurrent(retained, read: read)
        guard case .reviewedInvestmentTrade(let review) = retained.command.operations[0] else {
            throw DomainValidationError.invalidState("retained investment operation")
        }
        try requireRevision(retained, position: review.source.position)
        guard review.event.dates.recordedAt == retained.preparedAt else {
            throw DomainValidationError.conflict
        }
        try review.requireCurrentDay(at: retained.preparedAt)
        let projection = try InvestmentTradeProjection.evaluate(review, read: read)
        guard let reference = review.event.movements.first?.accountUnit,
            let unit = read.ledger.units.first(where: { $0.id == reference.id }),
            let account = read.ledger.accounts.first(where: { $0.id == unit.account.id }),
            let asset = read.ledger.capital.assets.first(where: { $0.asset.id == review.source.position.asset.id })
        else { throw DomainValidationError.missingReference("investment review owner") }
        return .init(
            review: review, asset: asset, cashUnit: unit, account: account, projection: projection,
            command: retained.command, expectedBasis: retained.basis)
    }
    /// A quote edit or new owner uses its own review; it is not a metadata correction.
    public static func metadata(
        _ retained: NativeReviewedLedgerCommand, read: FinancialEngineRead
    ) throws -> NativeInvestmentMetadataPrepared? {
        guard retained.basis == read.basis else { throw DomainValidationError.conflict }
        guard retained.command.operations.count == 1 else {
            let changesExisting = retained.command.operations.contains { operation in
                guard case .investmentAsset(let value) = operation else { return false }
                return read.ledger.capital.assets.contains { $0.asset.id == value.asset.id }
            }
            if changesExisting { throw DomainValidationError.invalidState("retained investment operation") }
            return nil
        }
        guard case .investmentAsset(let owner) = retained.command.operations[0],
            let original = read.ledger.capital.assets.first(where: { $0.asset.id == owner.asset.id })
        else { return nil }
        try requireCurrent(retained, read: read)
        guard owner.allocationTarget == original.allocationTarget else { return nil }
        guard owner.asset.metadata == original.asset.metadata, owner.asset.metadata.state.isActive,
            owner.asset.definition.kind == original.asset.definition.kind,
            owner.actions == original.actions, owner.maximumAgeBySource == original.maximumAgeBySource
        else { throw DomainValidationError.conflict }
        if owner.quotes != original.quotes || owner.selectedQuote != original.selectedQuote {
            guard owner.asset.definition == original.asset.definition else {
                throw DomainValidationError.invalidState("mixed investment asset review")
            }
            return nil
        }
        let expected = ExpectedLedgerRevision(
            target: .asset(.init(spaceID: retained.basis.spaceID, id: original.asset.id)),
            revision: original.asset.metadata.revision)
        guard retained.command.identity.expectedRevisions == [expected] else { throw DomainValidationError.conflict }
        try requireMetadataOwner(owner, in: read.ledger)
        return .init(original: original, owner: owner, command: retained.command, expectedBasis: retained.basis)
    }
    private static func requireMetadataOwner(_ owner: InvestmentAsset, in book: LedgerBook) throws {
        let capital = LedgerCapitalCatalog(
            debts: book.capital.debts, assets: book.capital.assets.map { $0.asset.id == owner.asset.id ? owner : $0 },
            holdings: book.capital.holdings, noncash: book.capital.noncash,
            snapshots: book.capital.snapshots)
        _ = try LedgerBook(
            spaceID: book.spaceID, generation: book.generation, accounts: book.accounts, units: book.units,
            openings: book.openings, events: book.events, catalog: book.catalog, planning: book.planning,
            capital: capital, execution: book.execution)
    }
    private static func requireCurrent(_ retained: NativeReviewedLedgerCommand, read: FinancialEngineRead) throws {
        guard retained.basis == read.basis else { throw DomainValidationError.conflict }
        guard retained.command.operations.count == 1 else {
            throw DomainValidationError.invalidState("retained investment operation")
        }
        let units = read.ledger.units.sorted { $0.id.rawValue.uuidString < $1.id.rawValue.uuidString }
        guard retained.units == units else { throw DomainValidationError.conflict }
    }
    private static func requireRevision(_ retained: NativeReviewedLedgerCommand, position: AssetPosition) throws {
        let expected = ExpectedLedgerRevision(
            target: .assetPosition(.init(spaceID: retained.basis.spaceID, id: position.id)),
            revision: position.metadata.revision)
        guard retained.command.identity.expectedRevisions == [expected] else {
            throw DomainValidationError.conflict
        }
    }
}
