import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@Suite("Atomic native debt repayments")
struct NativeDebtRepaymentTests {
    @Test func partialRepaymentAndOriginalRetryRetainCashAndDebtExactlyOnce() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("debt-ledger.sqlite")
        let repository = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        _ = try await repository.commit(
            fixture.setup(), expectedBasis: try await repository.read(spaceID: fixture.space).basis, at: fixture.instant
        )
        let debt = try Debt(
            metadata: .init(spaceID: fixture.space, createdAt: fixture.instant),
            definition: .init(name: "Personal loan", direction: .owed, principal: Money("100", currency: .eur)))
        let plan = try DebtPlan(debt: debt, opened: fixture.day, policy: .init(accrual: .interestFree))
        _ = try await repository.commit(
            fixture.command("debt owner", [.debt(plan)]),
            expectedBasis: try await repository.read(spaceID: fixture.space).basis, at: fixture.instant)
        let source = try await repository.read(spaceID: fixture.space)
        let owner = try #require(source.ledger.capital.debts.first)
        let command = try repayment(fixture, read: source, owner: owner, principal: "70")
        let accepted = try await repository.commit(command, expectedBasis: source.basis, at: fixture.instant)
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let result = try await reopened.read(spaceID: fixture.space)
        #expect(result == accepted.read)
        #expect(result.ledger.events.count == 1)
        let retained = try #require(result.ledger.capital.debts.first)
        #expect(retained.settlements.count == 1)
        #expect(
            try result.ledger.balance(for: fixture.sourceOpening.accountUnit, asOf: fixture.day).basis
                == .anchored(Money("430", currency: .eur)))
        let context = try FinancialCalculationContext(basis: result.basis, cutoff: fixture.day, reportingCurrency: .eur)
        let calculation = try DebtEngine.evaluate(
            retained.calculation(events: result.ledger.events), context: context, currentBasis: result.basis)
        let position = try #require(calculation.value)
        let remaining = try ExactRational(ExactDecimal("30"))
        #expect(position.principal.value == remaining)
        #expect(position.overpayment.value.isZero)
        let replay = try await reopened.commit(
            command, expectedBasis: source.basis, at: fixture.instant.addingTimeInterval(86400))
        #expect(replay.application.replayed)
        #expect(replay.application.result == accepted.application.result)
        #expect(replay.read == result)
        #expect(try LedgerArchive.decode(LedgerArchive.encode(result.ledger), spaceID: fixture.space) == result.ledger)
        let restored = try LedgerRestore.rebuild(result.ledger, destination: SpaceID())
        #expect(restored.book.capital.debts[0].settlements.count == 1)
        #expect(restored.book.journal.isEmpty)
        #expect(
            try LedgerArchive.decode(LedgerArchive.encode(restored.book), spaceID: restored.book.spaceID)
                == restored.book)
    }

    @Test func overpaymentRequiresExplicitReviewAndRetainsCreditExactly() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = try directory(); defer { try? FileManager.default.removeItem(at: folder) }
        let repository = try await seeded(fixture, url: folder.appendingPathComponent("ledger.sqlite"))
        let first = try await repository.read(spaceID: fixture.space)
        let firstOwner = try #require(first.ledger.capital.debts.first)
        _ = try await repository.commit(
            repayment(fixture, read: first, owner: firstOwner, principal: "70"),
            expectedBasis: first.basis, at: fixture.instant)
        let source = try await repository.read(spaceID: fixture.space)
        let owner = try #require(source.ledger.capital.debts.first)
        let unconfirmed = try repayment(fixture, read: source, owner: owner, principal: "40")
        guard case .reviewedDebtSettlement(let review) = unconfirmed.operations[0] else {
            Issue.record("review missing"); return
        }
        let projection = try DebtRepaymentProjection.evaluate(review, in: source.ledger)
        #expect(projection.requiresOverpaymentConfirmation)
        await #expect(throws: DomainValidationError.invalidState("debt overpayment confirmation required")) {
            try await repository.commit(unconfirmed, expectedBasis: source.basis, at: fixture.instant)
        }
        #expect(try await repository.read(spaceID: fixture.space) == source)
        let confirmed = try repayment(fixture, read: source, owner: owner, principal: "40", confirmed: true)
        let accepted = try await repository.commit(confirmed, expectedBasis: source.basis, at: fixture.instant)
        let context = try FinancialCalculationContext(
            basis: accepted.read.basis, cutoff: fixture.day, reportingCurrency: .eur)
        let retained = try #require(accepted.read.ledger.capital.debts.first)
        let value = try #require(
            DebtEngine.evaluate(
                retained.calculation(events: accepted.read.ledger.events),
                context: context, currentBasis: accepted.read.basis
            ).value)
        let credit = try ExactRational(ExactDecimal("10"))
        #expect(value.principal.value.isZero); #expect(value.overpayment.value == credit)
        #expect(
            try accepted.read.ledger.balance(for: fixture.sourceOpening.accountUnit, asOf: fixture.day).basis
                == .anchored(Money("390", currency: .eur)))
    }

    @Test func preSaveFailureAndLostAcknowledgementPreserveAtomicEffects() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = try directory(); defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("ledger.sqlite")
        let repository = try await seeded(fixture, url: url)
        let source = try await repository.read(spaceID: fixture.space)
        let owner = try #require(source.ledger.capital.debts.first)
        let command = try repayment(fixture, read: source, owner: owner, principal: "70")
        let failed = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner,
            commitObserver: { if $0 == .beforeSave { throw DomainValidationError.conflict } }, clock: Date.init)
        await #expect(throws: DomainValidationError.conflict) {
            try await failed.commit(command, expectedBasis: source.basis, at: fixture.instant)
        }
        #expect(try await repository.read(spaceID: fixture.space) == source)
        let readOnly = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, allowsWrites: false, clock: Date.init)
        await #expect(throws: LedgerPersistenceError.readOnly) {
            try await readOnly.commit(command, expectedBasis: source.basis, at: fixture.instant)
        }
        let interrupted = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner,
            commitObserver: { if $0 == .afterSaveBeforeAcknowledgement { throw DomainValidationError.conflict } },
            clock: Date.init)
        await #expect(throws: DomainValidationError.conflict) {
            try await interrupted.commit(command, expectedBasis: source.basis, at: fixture.instant)
        }
        let replay = try await repository.commit(command, expectedBasis: source.basis, at: fixture.instant)
        #expect(replay.application.replayed); #expect(replay.read.ledger.events.count == 1)
        #expect(replay.read.ledger.capital.debts[0].settlements.count == 1)
        let changed = try LedgerCommand(
            identity: command.identity, operations: [.debt(owner)], authorDeviceID: command.authorDeviceID)
        await #expect(throws: DomainValidationError.conflict) {
            try await repository.commit(changed, expectedBasis: source.basis, at: fixture.instant)
        }
    }

    @Test func midnightStaleOwnerAndRemovingLinkedActualAreRejectedWithoutEffect() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = try directory(); defer { try? FileManager.default.removeItem(at: folder) }
        let repository = try await seeded(fixture, url: folder.appendingPathComponent("ledger.sqlite"))
        let source = try await repository.read(spaceID: fixture.space)
        let owner = try #require(source.ledger.capital.debts.first)
        let command = try repayment(fixture, read: source, owner: owner, principal: "70")
        await #expect(throws: DomainValidationError.invalidState("debt repayment review date changed")) {
            try await repository.commit(
                command, expectedBasis: source.basis, at: fixture.instant.addingTimeInterval(86400))
        }
        #expect(try await repository.read(spaceID: fixture.space) == source)
        let accepted = try await repository.commit(command, expectedBasis: source.basis, at: fixture.instant)
        await #expect(throws: DomainValidationError.conflict) {
            try await repository.commit(
                repayment(fixture, read: source, owner: owner, principal: "10"),
                expectedBasis: source.basis, at: fixture.instant)
        }
        let event = try #require(accepted.read.ledger.events.first)
        let expected = ExpectedLedgerRevision(
            target: .event(.init(spaceID: fixture.space, id: event.id)), revision: event.metadata.revision)
        let removal = try fixture.command(
            "remove linked actual", [.trashEvents([event.id])],
            identity: .init(payloadDigest: "remove linked actual", expectedRevisions: [expected]))
        await #expect(throws: DomainValidationError.missingReference("debt settlement actual")) {
            try await repository.commit(removal, expectedBasis: accepted.read.basis, at: fixture.instant)
        }
        #expect(try await repository.read(spaceID: fixture.space) == accepted.read)
    }

    private func directory() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }
    private func seeded(_ fixture: NativeLedgerFixture, url: URL) async throws -> SwiftDataLedgerRepository {
        let repository = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        _ = try await repository.commit(
            fixture.setup(), expectedBasis: try await repository.read(spaceID: fixture.space).basis, at: fixture.instant
        )
        let debt = try Debt(
            metadata: .init(spaceID: fixture.space, createdAt: fixture.instant),
            definition: .init(name: "Personal loan", direction: .owed, principal: Money("100", currency: .eur)))
        let plan = try DebtPlan(debt: debt, opened: fixture.day, policy: .init(accrual: .interestFree))
        _ = try await repository.commit(
            fixture.command("debt owner", [.debt(plan)]),
            expectedBasis: try await repository.read(spaceID: fixture.space).basis, at: fixture.instant)
        return repository
    }

    func repayment(
        _ fixture: NativeLedgerFixture, read: FinancialEngineRead, owner: DebtPlan, principal: String,
        confirmed: Bool = false
    ) throws -> LedgerCommand {
        let amount = try Money(principal, currency: .eur)
        let zero = try Money("0", currency: .eur)
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let component = try EventComponent(metadata: metadata, purpose: .debtPrincipal, amount: amount)
        let reference = ScopedReference<EventComponent>(spaceID: fixture.space, id: component.id)
        let movement = try AccountMovement(
            metadata: metadata, component: reference, unit: fixture.sourceUnit, amount: amount.negated())
        let event = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: fixture.day, recordedAt: fixture.instant),
            content: .init(components: [component], movements: [movement]))
        let settlement = try DebtSettlement(
            metadata: metadata, debt: .init(spaceID: fixture.space, id: owner.debt.id), kind: .payment(reference),
            amounts: .init(principal: amount, interest: zero, fees: zero, actualMoney: amount))
        let review = try ReviewedDebtSettlement(
            basis: read.basis, source: owner, event: event, settlement: .init(settlement, date: fixture.day),
            cutoff: fixture.day, timeZoneIdentifier: "UTC", confirmedOverpayment: confirmed)
        let expected = ExpectedLedgerRevision(
            target: .debt(.init(spaceID: fixture.space, id: owner.debt.id)), revision: owner.debt.metadata.revision)
        return try fixture.command(
            "synthetic repayment" + principal, [.reviewedDebtSettlement(review)],
            identity: .init(payloadDigest: "synthetic repayment" + principal, expectedRevisions: [expected]),
            detailed: true)
    }
}
