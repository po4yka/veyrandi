import Foundation
public import VeyrandiCore

extension NativeInvestmentRetainedPreparation {
    /// Restores display facts only from the original full trusted source; it creates no intent or authority.
    public static func price(
        _ retained: NativeReviewedLedgerCommand, read: FinancialEngineRead
    ) throws -> NativeInvestmentPricePrepared? {
        guard retained.basis == read.basis else { throw DomainValidationError.conflict }
        guard try hasSinglePriceOperation(retained, read: read) else { return nil }
        guard case .investmentAsset(let owner) = retained.command.operations[0],
            let original = read.ledger.capital.assets.first(where: { $0.asset.id == owner.asset.id })
        else { return nil }
        let units = read.ledger.units.sorted { $0.id.rawValue.uuidString < $1.id.rawValue.uuidString }
        guard retained.units == units else { throw DomainValidationError.conflict }
        guard owner.asset == original.asset else {
            if owner.quotes == original.quotes, owner.selectedQuote == original.selectedQuote { return nil }
            throw DomainValidationError.invalidState("mixed investment asset review")
        }
        guard owner.actions == original.actions, owner.maximumAgeBySource == original.maximumAgeBySource,
            owner.asset.metadata.state.isActive
        else { throw DomainValidationError.conflict }
        guard let quote = try retainedPrice(owner, original: original, at: retained.preparedAt) else { return nil }
        let expected = ExpectedLedgerRevision(
            target: .asset(.init(spaceID: read.basis.spaceID, id: original.asset.id)),
            revision: original.asset.metadata.revision)
        guard retained.command.identity.expectedRevisions == [expected] else { throw DomainValidationError.conflict }
        _ = try read.ledger.applying(retained.command, at: retained.preparedAt)
        return .init(
            original: original, owner: owner, quote: quote, command: retained.command, expectedBasis: retained.basis)
    }
    private static func hasSinglePriceOperation(
        _ retained: NativeReviewedLedgerCommand, read: FinancialEngineRead
    ) throws -> Bool {
        if retained.command.operations.count == 1 { return true }
        let changesExisting = retained.command.operations.contains { operation in
            if case .investmentAsset(let owner) = operation {
                return read.ledger.capital.assets.contains { $0.asset.id == owner.asset.id }
            }
            return false
        }
        if changesExisting { throw DomainValidationError.invalidState("retained investment operation") }
        return false
    }
    private static func retainedPrice(
        _ owner: InvestmentAsset, original: InvestmentAsset, at instant: Date
    ) throws -> PriceObservation? {
        guard let selected = owner.selectedQuote, let quote = owner.quotes.first(where: { $0.id == selected.id }),
            quote.basis.origin == .manual, quote.basis.observedAt == instant
        else { return nil }
        var expected = original.quotes
        if let index = expected.firstIndex(where: { $0.id == quote.id }) {
            guard quote.metadata == expected[index].metadata else { throw DomainValidationError.conflict }
            expected[index] = quote
        } else {
            guard quote.metadata.createdAt == instant else { throw DomainValidationError.conflict }
            expected.append(quote)
        }
        guard owner.quotes == expected, selected.spaceID == original.asset.metadata.spaceID else {
            throw DomainValidationError.invalidState("mixed investment price review")
        }
        return quote
    }
}
