import Testing
import VeyrandiCore

@Suite struct BillCalculationTests {
    @Test func forgivenessReducesReceivableAndKeepsPersonalCost() throws {
        let base = try FinancialEngineFixture()
        let event = try base.expense("100")
        let component = try #require(event.components.first)
        let bill = try SplitBill(
            metadata: base.metadata, name: "Synthetic bill",
            actual: .init(spaceID: base.metadata.spaceID, id: component.id), total: Money("100", currency: .usd))
        let ref = ScopedReference(spaceID: base.metadata.spaceID, id: bill.id)
        let owner = try BillParticipant(metadata: base.metadata, bill: ref, name: "Owner")
        let guest = try BillParticipant(metadata: base.metadata, bill: ref, name: "Guest")
        let personal = try BillShare(
            metadata: base.metadata, bill: ref,
            definition: .init(
                participant: .init(spaceID: base.metadata.spaceID, id: owner.id), amount: Money("60", currency: .usd),
                personal: true))
        let shared = try BillShare(
            metadata: base.metadata, bill: ref,
            definition: .init(
                participant: .init(spaceID: base.metadata.spaceID, id: guest.id), amount: Money("40", currency: .usd),
                personal: false))
        let settlement = try BillSettlement(
            metadata: base.metadata,
            share: .init(spaceID: base.metadata.spaceID, id: shared.id), date: base.day,
            amount: Money("10", currency: .usd), kind: .forgiven(reason: "Explicit agreement"))
        let ledger = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
            openings: [base.opening], events: [event])
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        let read = BillCalculationRead(
            source: try .init(context: context, ledger: ledger), bill: bill,
            parties: .init(participants: [owner, guest]), shares: [personal, shared], settlements: [settlement])
        let result = try LifeCalculationEngine.bill(read, currentReadBasis: base.basis)
        #expect(result.value?.personalCost.value == (try ExactRational(ExactDecimal("60"))))
        #expect(result.value?.receivable.value == (try ExactRational(ExactDecimal("30"))))
        #expect(result.value?.receivedTotal.value == .zero)
        #expect(result.value?.forgivenTotal.value == (try ExactRational(ExactDecimal("10"))))
    }
}
