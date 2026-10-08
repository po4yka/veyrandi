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

    // MARK: F98 cross-batch import idempotency

    private func batch(
        _ fixture: LedgerFixture, digest: String, rowIDs: [String], states: [ImportRowState] = []
    ) throws -> ImportBatch {
        let rows = try rowIDs.enumerated().map { index, id in
            try ImportRow(
                metadata: fixture.metadata, stableSourceRowID: id, candidate: candidate(fixture),
                state: index < states.count ? states[index] : .ready)
        }
        let source = try ImportSourceIdentity(sourceName: "Synthetic file", contentDigest: digest)
        return try ImportBatch(
            metadata: fixture.metadata, configuration: .init(source: source, mapping: mapping()), rows: rows)
    }

    @Test("A row accepted under the same digest and row identity returns its earlier result")
    func priorAcceptanceIsFound() throws {
        let fixture = try LedgerFixture()
        let earlier = ScopedReference<CommandResult>(spaceID: fixture.metadata.spaceID, id: .init())
        let prior = [
            try PriorImportAcceptance(contentDigest: "digest-A", stableSourceRowID: "row1", result: earlier),
            try PriorImportAcceptance(contentDigest: "digest-B", stableSourceRowID: "row2", result: earlier),
        ]
        let current = try batch(fixture, digest: "digest-A", rowIDs: ["row1", "row2", "row3"])
        #expect(try current.priorResults(in: prior) == ["row1": earlier])
        #expect(try current.priorResults(in: []).isEmpty)
        let otherSpace = ScopedReference<CommandResult>(spaceID: SpaceID(), id: .init())
        #expect(throws: DomainValidationError.scopeMismatch) {
            try current.priorResults(in: [
                PriorImportAcceptance(contentDigest: "digest-A", stableSourceRowID: "row1", result: otherSpace)
            ])
        }
    }

    @Test("A row already accepted in an earlier batch cannot be selected again")
    func acceptedRowCannotBeSelectedAgain() throws {
        let fixture = try LedgerFixture()
        let earlier = ScopedReference<CommandResult>(spaceID: fixture.metadata.spaceID, id: .init())
        let prior = [try PriorImportAcceptance(contentDigest: "digest-A", stableSourceRowID: "row1", result: earlier)]
        let current = try batch(fixture, digest: "digest-A", rowIDs: ["row1", "row2"])
        let accepted = try #require(current.rows.first { $0.stableSourceRowID == "row1" })
        let fresh = try #require(current.rows.first { $0.stableSourceRowID == "row2" })
        #expect(throws: DomainValidationError.invalidState("import selection")) {
            try current.selectedRows([accepted.id], prior: prior)
        }
        #expect(try current.selectedRows([fresh.id], prior: prior) == [fresh])
        let otherDigest = try batch(fixture, digest: "digest-C", rowIDs: ["row1"])
        #expect(try otherDigest.selectedRows(Set(otherDigest.rows.map(\.id)), prior: prior) == otherDigest.rows)
    }

    // MARK: F100 trashed and archived import rows

    @Test("Trashed and archived ready rows cannot be selected; active rows and an empty selection can")
    func inactiveRowsAreNotSelectable() throws {
        let fixture = try LedgerFixture()
        let spaceID = fixture.metadata.spaceID
        func row(_ id: String, _ state: LifecycleState) throws -> ImportRow {
            try ImportRow(
                metadata: RecordMetadata.fixture(spaceID: spaceID, createdAt: fixture.metadata.createdAt, state: state),
                stableSourceRowID: id, candidate: candidate(fixture))
        }
        let active = try row("active", .active)
        let trashed = try row("trashed", .trashed(removedAt: Date(timeIntervalSince1970: 100)))
        let archived = try row("archived", .archived)
        let source = try ImportSourceIdentity(sourceName: "Synthetic file", contentDigest: "digest-A")
        let batch = try ImportBatch(
            metadata: fixture.metadata, configuration: .init(source: source, mapping: mapping()),
            rows: [active, trashed, archived])
        #expect(try batch.selectedRows([active.id], prior: []) == [active])
        #expect(try batch.selectedRows([], prior: []).isEmpty)
        for inactive in [trashed, archived] {
            #expect(throws: DomainValidationError.invalidState("import selection")) {
                try batch.selectedRows([inactive.id], prior: [])
            }
        }
    }

    // MARK: F101 non-finite review instants

    private func evidenceReferences(_ fixture: LedgerFixture) -> Set<ScopedReference<SourceEvidence>> {
        [.init(spaceID: fixture.metadata.spaceID, id: .init())]
    }

    @Test("A match decision and a counterparty alias need a finite review time", arguments: [Double.infinity, .nan])
    func reviewTimeMustBeFinite(seconds: Double) throws {
        let fixture = try LedgerFixture()
        let instant = Date(timeIntervalSinceReferenceDate: seconds)
        #expect(throws: DomainValidationError.invalidValue("review time")) {
            try MatchDecision(
                evidence: evidenceReferences(fixture), outcome: .separate, basis: "reviewed", reviewedAt: instant)
        }
        #expect(throws: DomainValidationError.invalidValue("review time")) {
            try CounterpartyAlias(
                counterparty: .init(spaceID: fixture.metadata.spaceID, id: .init()), name: "Synthetic shop",
                reviewedAt: instant)
        }
        _ = try MatchDecision(
            evidence: evidenceReferences(fixture), outcome: .separate, basis: "reviewed",
            reviewedAt: Date(timeIntervalSince1970: 100))
        _ = try CounterpartyAlias(
            counterparty: .init(spaceID: fixture.metadata.spaceID, id: .init()), name: "Synthetic shop",
            reviewedAt: Date(timeIntervalSince1970: 100))
    }

    // MARK: F93 match decision basis

    @Test("A match decision needs a non-blank basis", arguments: ["", "   ", "\n\t"])
    func blankBasisIsRejected(basis: String) throws {
        let fixture = try LedgerFixture()
        #expect(throws: DomainValidationError.invalidValue("empty name")) {
            try MatchDecision(
                evidence: evidenceReferences(fixture), outcome: .separate, basis: basis,
                reviewedAt: Date(timeIntervalSince1970: 100))
        }
        let decision = try MatchDecision(
            evidence: evidenceReferences(fixture), outcome: .separate, basis: "amount and date reviewed",
            reviewedAt: Date(timeIntervalSince1970: 100))
        #expect(decision.basis == "amount and date reviewed")
    }
}
