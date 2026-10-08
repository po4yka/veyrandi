import Testing
import VeyrandiCore

/// F642: user-entered money in obligation, debt, split-bill and business records is at entry precision.
/// This includes coverage, settlement, payoff and opening fee amounts.
@Suite struct ResidualEntryPrecisionTests {
    private func records(_ amount: Money) throws -> [(name: String, make: @Sendable () throws -> Void)] {
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let reference = ScopedReference<EventComponent>(spaceID: metadata.spaceID, id: EntityID())
        let participant = ScopedReference<BillParticipant>(spaceID: metadata.spaceID, id: EntityID())
        let exact = try Money("100.00", currency: amount.currency)
        let zero = try Money("0", currency: amount.currency)
        let debt = try Debt(
            metadata: metadata, definition: DebtDefinition(name: "Loan", direction: .owed, principal: exact))
        let input = try DebtCalculationInput(debt: debt, opened: day)
        return [
            ("coverage obligation money", { _ = try CoverageAmounts(obligationMoney: amount, actualMoney: exact) }),
            ("coverage actual money", { _ = try CoverageAmounts(obligationMoney: exact, actualMoney: amount) }),
            (
                "settlement principal",
                { _ = try DebtSettlementAmounts(principal: amount, interest: zero, fees: zero) }
            ),
            (
                "settlement interest",
                { _ = try DebtSettlementAmounts(principal: exact, interest: amount, fees: zero) }
            ),
            ("settlement fees", { _ = try DebtSettlementAmounts(principal: exact, interest: zero, fees: amount) }),
            (
                "settlement actual money",
                { _ = try DebtSettlementAmounts(principal: exact, interest: zero, fees: zero, actualMoney: amount) }
            ),
            ("payoff minimum", { _ = try DebtPayoffLoan(input: input, minimum: amount) }),
            ("payoff fee", { _ = try DebtPayoffLoan(input: input, minimum: zero, feesByDate: [day: amount]) }),
            (
                "initial fees",
                {
                    _ = try DebtCalculationInput(
                        debt: debt, opened: day, policy: DebtCalculationPolicy(initialFees: amount))
                }
            ),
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
