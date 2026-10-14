import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeInvestmentRetainedPreparationTests {
    @Test func retainedOpeningReconstructsExactOriginalAndProposedFactsWithoutNewIntent() throws {
        let fixture = try NativeEntryFixture(); let read = try installed(fixture)
        let original = read.ledger.capital.holdings[0]
        var input = NativeInvestmentOpeningCorrectionInput(
            source: original, cutoff: fixture.day, timeZoneIdentifier: "UTC")
        input.account = .init(spaceID: fixture.space, id: fixture.source.id); input.costPolicy = .average
        let prepared = try NativeInvestmentOpeningPreparation.prepare(
            input,
            opening: .init(quantity: .init("12"), ownershipPercent: .init("50"), cost: Money("0.0001", currency: .eur)),
            read: read, deviceID: fixture.device, at: fixture.instant)
        let retained = try NativeReviewedLedgerCommand(
            command: prepared.command, source: read, preparedAt: fixture.instant)
        let recovered = try NativeInvestmentRetainedPreparation.opening(retained, read: read)
        #expect(recovered == prepared)
        #expect(recovered.review.source == original)
        #expect(recovered.review.opening.cost?.amount.canonicalString == "0.0001")
        #expect(read.ledger.events.isEmpty)
        #expect(read.ledger.capital.holdings[0] == original)
    }
    @Test(arguments: [TradeSide.buy, .sell])
    func retainedTradeReconstructsOriginalProjectionAndKeepsFrozenIdentities(_ side: TradeSide) throws {
        let fixture = try NativeEntryFixture(); let read = try installed(fixture)
        var input = NativeInvestmentTradeInput(
            source: read.ledger.capital.holdings[0], side: side, cutoff: fixture.day, timeZoneIdentifier: "UTC")
        input.unit = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        let prepared = try NativeInvestmentTradePreparation.prepare(
            input,
            amounts: .init(quantity: .init("1"), gross: Money("1", currency: .eur), fees: Money("0", currency: .eur)),
            read: read, deviceID: fixture.device, at: fixture.instant)
        let retained = try NativeReviewedLedgerCommand(
            command: prepared.command, source: read, preparedAt: fixture.instant)
        let recovered = try NativeInvestmentRetainedPreparation.trade(retained, read: read)
        #expect(recovered == prepared)
        #expect(recovered.command.identity == retained.command.identity)
        #expect(recovered.review.event == prepared.review.event)
        #expect(recovered.review.selectedLots == prepared.review.selectedLots)
        #expect(read.ledger.events.isEmpty)
        if side == .sell {
            let gain = try #require(recovered.projection.disposal?.realizedGain)
            #expect(gain.value == (try ExactRational(canonicalNumerator: "29999", canonicalDenominator: "30000")))
        }
    }
    @Test func selectedLotsRemainExplicitAndChangedBasisCompoundOrUnitContextCannotRecover() throws {
        let fixture = try NativeEntryFixture(); let read = try installed(fixture, policy: .selectedLots)
        var input = NativeInvestmentTradeInput(
            source: read.ledger.capital.holdings[0], side: .sell, cutoff: fixture.day, timeZoneIdentifier: "UTC")
        input.unit = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        let selected = try SpecificLotQuantity(
            lot: .init(spaceID: fixture.space, id: input.source.records.lots[0].id), quantity: .init("1"))
        input.selectedLots = [selected]
        let prepared = try NativeInvestmentTradePreparation.prepare(
            input,
            amounts: .init(quantity: .init("1"), gross: Money("1", currency: .eur), fees: Money("0", currency: .eur)),
            read: read, deviceID: fixture.device, at: fixture.instant)
        let retained = try NativeReviewedLedgerCommand(
            command: prepared.command, source: read, preparedAt: fixture.instant)
        #expect(try NativeInvestmentRetainedPreparation.trade(retained, read: read) == prepared)
        #expect(prepared.projection.disposal?.allocations == input.selectedLots)
        let accepted = try fixture.read(read.ledger.applying(prepared.command, at: fixture.instant).book)
        #expect(throws: DomainValidationError.conflict) {
            try NativeInvestmentRetainedPreparation.trade(retained, read: accepted)
        }
        let foreign = try FinancialEngineRead(
            ledger: read.ledger,
            basis: .init(
                spaceID: fixture.space, principal: .init(), storeID: fixture.storeID,
                storeGeneration: read.ledger.generation,
                accessRevision: read.basis.accessRevision))
        #expect(throws: DomainValidationError.conflict) {
            try NativeInvestmentRetainedPreparation.trade(retained, read: foreign)
        }
        let compound = try fixture.command("compound", prepared.command.operations + [.account(fixture.source)])
        let extra = try NativeReviewedLedgerCommand(
            command: compound, basis: read.basis, units: retained.units, preparedAt: fixture.instant)
        #expect(throws: DomainValidationError.invalidState("retained investment operation")) {
            try NativeInvestmentRetainedPreparation.trade(extra, read: read)
        }
        let badUnits = try NativeReviewedLedgerCommand(
            command: prepared.command, basis: read.basis, units: [], preparedAt: fixture.instant)
        #expect(throws: DomainValidationError.conflict) {
            try NativeInvestmentRetainedPreparation.trade(badUnits, read: read)
        }
        #expect(throws: DomainValidationError.invalidState("retained investment operation")) {
            try NativeInvestmentRetainedPreparation.opening(retained, read: read)
        }
        let unbound = try fixture.command("missing-original-revision", prepared.command.operations)
        let badRevision = try NativeReviewedLedgerCommand(
            command: unbound, basis: read.basis, units: retained.units, preparedAt: fixture.instant)
        #expect(throws: DomainValidationError.conflict) {
            try NativeInvestmentRetainedPreparation.trade(badRevision, read: read)
        }
        #expect(read.ledger.events.isEmpty)
    }
    private func installed(
        _ fixture: NativeEntryFixture, policy: CostBasisPolicy = .fifo
    ) throws -> FinancialEngineRead {
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let read = try fixture.read(book)
        var input = NativeInvestmentInput(spaceID: fixture.space, cutoff: fixture.day)
        input.currency = .eur; input.name = "Retained shares"; input.unitName = "shares"
        input.date = try fixture.day.adding(days: -1)
        let prepared = try NativeInvestmentPreparation.prepare(
            input,
            opening: .init(quantity: .init("3"), ownershipPercent: .init("50"), cost: Money("0.0001", currency: .eur)),
            read: read, deviceID: fixture.device, at: fixture.instant)
        let installed = try fixture.read(book.applying(prepared.command, at: fixture.instant).book)
        guard policy != .fifo else { return installed }
        var correction = NativeInvestmentOpeningCorrectionInput(
            source: installed.ledger.capital.holdings[0], cutoff: fixture.day, timeZoneIdentifier: "UTC")
        correction.costPolicy = policy
        let changed = try NativeInvestmentOpeningPreparation.prepare(
            correction,
            opening: .init(quantity: .init("3"), ownershipPercent: .init("50"), cost: Money("0.0001", currency: .eur)),
            read: installed, deviceID: fixture.device, at: fixture.instant)
        return try fixture.read(installed.ledger.applying(changed.command, at: fixture.instant).book)
    }
}
