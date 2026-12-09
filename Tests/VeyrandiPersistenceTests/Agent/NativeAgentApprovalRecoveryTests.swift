import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeAgentApprovalRecoveryTests {
    @Test(arguments: ["read", "reject", "revoke", "readFailure"])
    func theJournalSettlesAnApprovalAfterItsReplyIsLost(action: String) async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (account, _) = try await fixture.setUp()
        let now = NativeAgentFixture.instant
        let proposal = try await propose("5", in: fixture, account: account, at: now)
        let repository = try await interrupted(fixture, at: .afterSaveBeforeAcknowledgement)
        await #expect(throws: CocoaError.self) {
            try await NativeAgentProposalReview.approve(
                proposal, store: fixture.proposals, repository: repository, at: now)
        }
        let reopened = fixture.proposals
        if action == "readFailure" {
            let unavailable = NativeAgentProposalStore(
                folder: fixture.folder.appending(path: "Proposals"), grants: fixture.grants
            ) { _ in throw CocoaError(.fileReadUnknown) }
            do {
                _ = try await unavailable.all(at: now)
                Issue.record("Recovery succeeded without a readable book.")
            } catch {
                #expect(error.code == .unavailable)
            }
        } else if action == "revoke" {
            try await reopened.revoke(grant: fixture.grant, at: now)
        } else if action == "reject" {
            await #expect(throws: DomainValidationError.conflict) { try await reopened.reject(proposal, at: now) }
        }
        let list = try await reopened.all(at: now)
        #expect(list.count == 1)
        #expect(list.first?.state == .approved)
        #expect(list.first?.resolvedAt == now)
        #expect(try await fixture.records(fixture.server()).count == 1)
    }

    @Test func anInterruptedApprovalWithoutACommitStillRequiresThePerson() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (account, _) = try await fixture.setUp()
        let now = NativeAgentFixture.instant
        let proposal = try await propose("5", in: fixture, account: account, at: now)
        let repository = try await interrupted(fixture, at: .beforeSave)
        await #expect(throws: CocoaError.self) {
            try await NativeAgentProposalReview.approve(
                proposal, store: fixture.proposals, repository: repository, at: now)
        }
        let reopened = fixture.proposals
        #expect(try await reopened.find(proposal.id, at: now) == proposal)
        #expect(try await fixture.records(fixture.server()).isEmpty)
        _ = try await NativeAgentProposalReview.approve(
            proposal, store: reopened, repository: fixture.repository, at: now)
        #expect(try await reopened.find(proposal.id, at: now)?.state == .approved)
        #expect(try await fixture.records(fixture.server()).count == 1)
    }

    @Test func aDecisionForAnExpiredFileCannotChangeItsReplacement() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (account, _) = try await fixture.setUp()
        let now = NativeAgentFixture.instant
        let first = try await propose("5", in: fixture, account: account, at: now)
        let store = fixture.proposals
        try await store.reject(first, at: now)
        let later = now.addingTimeInterval(NativeAgentProposalStore.retention + 1)
        let second = try await propose("8", in: fixture, account: account, at: later, id: first.id)
        await #expect(throws: DomainValidationError.conflict) {
            try await NativeAgentProposalReview.approve(
                first, store: store, repository: fixture.repository, at: later)
        }
        await #expect(throws: DomainValidationError.conflict) { try await store.reject(first, at: later) }
        #expect(try await store.find(first.id, at: later) == second)
        #expect(try await fixture.records(fixture.server()).isEmpty)
    }

    @Test func theQueueResolvesAWaitingProposalWhenItsGrantExpires() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (account, _) = try await fixture.setUp()
        let proposal = try await propose("5", in: fixture, account: account, at: NativeAgentFixture.instant)
        let expiry = try fixture.grants.grant(id: fixture.grant).expiresAt
        let stored = try #require(try await fixture.proposals.find(proposal.id, at: expiry))
        #expect(stored.state == .rejected)
        #expect(stored.resolvedAt == expiry)
        #expect(try await fixture.records(fixture.server()).isEmpty)
        let retention = NativeAgentProposalStore.retention
        #expect(try await fixture.proposals.find(proposal.id, at: expiry.addingTimeInterval(retention - 1)) != nil)
        #expect(try await fixture.proposals.find(proposal.id, at: expiry.addingTimeInterval(retention)) == nil)
    }

    private func propose(
        _ amount: String, in fixture: NativeAgentFixture, account: AccountUnit, at instant: Date, id: UUID = UUID()
    ) async throws -> NativeAgentProposal {
        let server = fixture.server(level: .propose, tools: NativeAgentWriteTools.tools(fixture.book(at: instant)))
        let input = NativeAgentFixture.add(NativeAgentFixture.row(amount, account: account), operation: id)
        let result = try #require(try await NativeAgentFixture.call(server, "add_records", input).value)
        #expect(result["status"] == "proposed")
        return try #require(try await fixture.proposals.find(id, at: instant))
    }

    private func interrupted(_ fixture: NativeAgentFixture, at stage: LedgerCommitStage) async throws
        -> SwiftDataLedgerRepository
    {
        let principal = try await fixture.repository.read(spaceID: fixture.space).basis.principal
        return try SwiftDataLedgerRepository(
            storeURL: fixture.folder.appending(path: "ledger.sqlite"), spaceID: fixture.space,
            localOwner: LocalIdentity(id: principal, displayName: "Local owner"),
            commitObserver: { if $0 == stage { throw CocoaError(.fileWriteUnknown) } }, clock: Date.init)
    }
}
