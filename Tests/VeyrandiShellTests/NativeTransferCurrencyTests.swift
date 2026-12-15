import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

extension NativeEntrySessionTests {
    @Test func aPausedQuoteCannotFollowAReusedUnitID() async throws {
        let (entry, repository, _) = try await harness()
        let initial = try #require(entry.ledger.financialRead)
        let source = try #require(initial.ledger.units.first)
        let usd = try AccountUnit(metadata: source.metadata, account: source.account, currency: .usd)
        let add = try LedgerCommand(
            identity: .init(payloadDigest: "second-currency", expectedRevisions: []),
            operations: [.unit(usd)], authorDeviceID: entry.ledger.deviceID)
        let next = try await repository.commit(add, expectedBasis: initial.basis, at: Date()).read
        await entry.ledger.load()
        let ref = ScopedReference<AccountUnit>(spaceID: initial.basis.spaceID, id: usd.id)
        await entry.change {
            $0.kind = .transfer
            $0.destination = ref
        }
        await entry.change {
            $0.amountText = "100"
            $0.feeText = "2"
            $0.receivedText = "90"
            $0.rateText = "0.9"
        }
        let prior = try #require(entry.draft)
        #expect(await entry.pause())
        let gel = try AccountUnit(id: usd.id, metadata: usd.metadata, account: usd.account, currency: .gel)
        let replace = try LedgerCommand(
            identity: .init(
                payloadDigest: "change-unit-currency",
                expectedRevisions: [.init(target: .unit(ref), revision: .initial)]),
            operations: [.unit(gel)], authorDeviceID: entry.ledger.deviceID)
        let current = try await repository.commit(replace, expectedBasis: next.basis, at: Date()).read
        let amounts = try NativeEntryAmounts(
            amount: Money("100", currency: .eur), received: Money("90", currency: .gel))
        #expect(throws: DomainValidationError.currencyMismatch) {
            try NativeEntryPreparation.prepare(
                prior, amounts: amounts, read: current, deviceID: entry.ledger.deviceID, instant: Date())
        }
        await entry.ledger.load()
        #expect(await entry.resumeSavedDraft(id: prior.id))
        let resumed = try #require(entry.draft)
        #expect(resumed.destination == ref && resumed.destinationCurrency == .gel)
        #expect(resumed.receivedText.isEmpty && resumed.rateText.isEmpty)
        #expect(resumed.amountText == "100" && resumed.feeText == "2")
        #expect(entry.book?.events.isEmpty == true)
    }
}
