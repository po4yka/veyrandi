import Foundation
import Testing
import VeyrandiCore

@Suite("Ledger capture drafts and imports")
struct LedgerCaptureTests {
    private func candidate(
        _ fixture: LedgerFixture, purpose: ComponentPurpose = .expense, amount: String = "10"
    ) throws -> DraftCandidate {
        DraftCandidate(
            purpose: purpose, accountUnit: .init(spaceID: fixture.metadata.spaceID, id: fixture.unit.id),
            amount: try Money(amount, currency: .eur),
            dates: try DateRoles(financialDate: FinancialDate(year: 2026, month: 10, day: 3)))
    }

    // MARK: F103 draft purpose and state coherence

    @Test(
        "A draft names one unit and one positive amount, so only direction-defined purposes can be complete",
        arguments: [
            ComponentPurpose.transferPrincipal, .assetPrincipal, .debtPrincipal, .interest, .reconciliation,
        ])
    func ambiguousPurposesAreIncomplete(purpose: ComponentPurpose) throws {
        let fixture = try LedgerFixture()
        let draft = try Draft(metadata: fixture.metadata, candidate: candidate(fixture, purpose: purpose))
        #expect(throws: DomainValidationError.invalidValue("draft purpose")) { try draft.requireComplete() }
    }

    @Test(
        "Expense, fee, deposit, income and refund purposes can be complete",
        arguments: [
            ComponentPurpose.expense, .fee, .depositExposure, .retainedDeposit, .income, .refund, .depositReturn,
        ])
    func directionDefinedPurposesAreComplete(purpose: ComponentPurpose) throws {
        let fixture = try LedgerFixture()
        let draft = try Draft(metadata: fixture.metadata, candidate: candidate(fixture, purpose: purpose))
        try draft.requireComplete()
    }

    @Test("Ready-for-review and accepted drafts need a complete candidate")
    func reviewedStatesNeedCompleteCandidate() throws {
        let fixture = try LedgerFixture()
        let result = ScopedReference<CommandResult>(spaceID: fixture.metadata.spaceID, id: .init())
        for state in [DraftState.readyForReview, .accepted(result)] {
            #expect(throws: DomainValidationError.invalidValue("incomplete draft")) {
                try Draft(metadata: fixture.metadata, candidate: .init(), review: .init(state: state))
            }
        }
        _ = try Draft(
            metadata: fixture.metadata, candidate: candidate(fixture), review: .init(state: .readyForReview))
        _ = try Draft(metadata: fixture.metadata, candidate: .init(), review: .init(state: .editing))
    }

    @Test("An invalid draft names at least one issue")
    func invalidDraftNeedsIssue() throws {
        let fixture = try LedgerFixture()
        #expect(throws: DomainValidationError.invalidValue("draft issues")) {
            try Draft(metadata: fixture.metadata, candidate: .init(), review: .init(state: .invalid([])))
        }
        _ = try Draft(
            metadata: fixture.metadata, candidate: .init(),
            review: .init(state: .invalid([.init(field: "amount", code: "missing")])))
    }

    // MARK: F125 import mapping validity

    private func mapping(
        format: String = "dd.MM.yyyy", columns: [ImportField: String] = [.date: "Date", .amount: "Amount"]
    ) throws -> ImportMapping {
        try ImportMapping(
            dateFormat: format, decimalSeparator: ",", expenseSign: .negative, fieldColumns: columns)
    }

    @Test("A mapping needs distinct non-blank date and amount columns")
    func invalidColumnMapsAreRejected() throws {
        let invalid: [[ImportField: String]] = [
            [:],
            [.date: "Date"],
            [.amount: "Amount"],
            [.date: "Date", .amount: "   "],
            [.date: "Booked", .amount: "Booked"],
            [.date: "Date", .amount: "Amount", .note: " Amount "],
        ]
        for columns in invalid {
            #expect(throws: DomainValidationError.invalidValue("import mapping")) {
                try mapping(columns: columns)
            }
        }
    }

    @Test("A mapping accepts only pinned date formats", arguments: ["yyyy-MM-dd HH:mm", "banana", "", "dd-MM"])
    func unknownDateFormatsAreRejected(format: String) throws {
        #expect(throws: DomainValidationError.invalidValue("import mapping")) { try mapping(format: format) }
    }

    @Test("A valid mapping keeps its columns and every pinned date format")
    func validMappings() throws {
        let valid = try mapping(columns: [.date: "Date", .amount: "Amount", .note: "Memo", .currency: "Ccy"])
        #expect(valid.fieldColumns[.note] == "Memo")
        #expect(try mapping(columns: [.date: " Date ", .amount: "Amount"]).fieldColumns[.date] == "Date")
        for format in ["yyyy-MM-dd", "dd.MM.yyyy", "dd/MM/yyyy", "MM/dd/yyyy", "yyyy/MM/dd"] {
            #expect(try mapping(format: format).dateFormat == format)
        }
    }
}
