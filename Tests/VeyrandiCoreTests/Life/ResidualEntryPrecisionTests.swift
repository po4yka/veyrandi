import Testing
import VeyrandiCore

/// F642: user-entered money in obligation, debt, split-bill and business records is at entry precision.
@Suite struct ResidualEntryPrecisionTests {
    private func records(_ amount: Money) throws -> [(name: String, make: @Sendable () throws -> Void)] {
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let reference = ScopedReference<EventComponent>(spaceID: metadata.spaceID, id: EntityID())
        let participant = ScopedReference<BillParticipant>(spaceID: metadata.spaceID, id: EntityID())
        return [
            ("obligation due", { _ = try ObligationTerms(direction: .payable, due: amount, dueDate: day) }),
            ("debt principal", { _ = try DebtDefinition(name: "Loan", direction: .owed, principal: amount) }),
            (
                "split bill total",
                { _ = try SplitBill(metadata: metadata, name: "Dinner", actual: reference, total: amount) }
            ),
            (
                "bill share",
                { _ = try BillShareDefinition(participant: participant, amount: amount, personal: false) }
            ),
            ("business share", { _ = try BusinessAllocationDefinition(purpose: .expense, share: amount) }),
            (
                "fixed manual tax",
                {
                    _ = try ManualTaxRule(
                        metadata: metadata, name: "Scenario", effective: FinancialDateRange(start: day, end: day),
                        method: .fixed(amount))
                }
            ),
        ]
    }

    @Test func subMinorUnitAmountsAreRejected() throws {
        for record in try records(Money("100.005", currency: .usd)) {
            #expect(throws: DomainValidationError.precisionLoss, "\(record.name)") { try record.make() }
        }
    }

    @Test func minorUnitAmountsAreAccepted() throws {
        for record in try records(Money("100.00", currency: .usd)) { try record.make() }
    }
}
