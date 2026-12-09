import Foundation
import Testing
import VeyrandiCore

@Suite("Integration analysis proposals")
struct AnalysisProposalTests {
    @Test("Proposal evidence cannot reference a different space")
    func proposalEvidenceScope() throws {
        let spaceID = SpaceID()
        let metadata = try RecordMetadata(spaceID: spaceID, createdAt: Date(timeIntervalSince1970: 0))
        #expect(throws: DomainValidationError.scopeMismatch) {
            try AnalysisProposal(
                metadata: metadata, run: .init(spaceID: spaceID, id: .init()),
                target: .event(.init(spaceID: spaceID, id: .init())),
                terms: .init(
                    expectedRevision: .initial, change: .note("Reviewed change"),
                    evidence: [.init(spaceID: SpaceID(), id: .init())]
                )
            )
        }
    }

    @Test("A proposal accepts only a change that fits its target and needs unique evidence")
    func proposalConsistency() throws {
        let spaceID = SpaceID()
        let category = ScopedReference<VeyrandiCore.Category>(spaceID: spaceID, id: .init())
        let amount = Money(try ExactDecimal("12.50"), currency: .usd)
        let date = try FinancialDate(year: 2026, month: 10, day: 1)
        let targets: [(String, ProposalTarget)] = [
            ("event", .event(.init(spaceID: spaceID, id: .init()))),
            ("budget", .budget(.init(spaceID: spaceID, id: .init()))),
            ("plan", .plan(.init(spaceID: spaceID, id: .init()))),
            ("funding", .funding(.init(spaceID: spaceID, id: .init()))),
            ("recurrence", .recurrence(.init(spaceID: spaceID, id: .init()))),
            ("category", .category(category)),
        ]
        let allowed: [String: Set<String>] = [
            "event": ["note", "amount", "date", "classification", "tags", "account"],
            "budget": ["note", "amount"],
            "plan": ["note", "amount", "date"],
            "funding": ["note", "funding"],
            "recurrence": ["note", "amount", "date"],
            "category": ["note"],
        ]
        let changes: [(String, ProposedChange)] = [
            ("note", .note("Reviewed change")), ("amount", .amount(amount)), ("date", .date(date)),
            ("classification", .classification(category)), ("funding", .funding(amount)),
            ("tags", .tags([.init(spaceID: spaceID, id: .init())])),
            ("account", .account(.init(spaceID: spaceID, id: .init()))),
        ]
        for (targetName, target) in targets {
            for (changeName, change) in changes {
                let make = {
                    try self.proposal(spaceID: spaceID, target: target, change: change)
                }
                if allowed[targetName]?.contains(changeName) == true {
                    _ = try make()
                } else {
                    #expect(throws: DomainValidationError.self, "\(changeName) on \(targetName)") { try make() }
                }
            }
        }
        #expect(throws: DomainValidationError.self, "empty tags") {
            try self.proposal(spaceID: spaceID, target: targets[0].1, change: .tags([]))
        }
        #expect(throws: DomainValidationError.self, "tag of another space") {
            try self.proposal(
                spaceID: spaceID, target: targets[0].1, change: .tags([.init(spaceID: SpaceID(), id: .init())]))
        }
        let evidence = ScopedReference<SourceEvidence>(spaceID: spaceID, id: .init())
        #expect(throws: DomainValidationError.missingReference("proposal evidence")) {
            try self.proposal(spaceID: spaceID, change: .note("No evidence"), evidence: [])
        }
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try self.proposal(spaceID: spaceID, change: .note("Twice"), evidence: [evidence, evidence])
        }
    }

    @Test("A proposal links only to an active validated run whose scope covers its target")
    func proposalRunLink() throws {
        let fixture = try AuthorizationFixture(runState: .validated)
        let linked = try proposal(spaceID: fixture.spaceID, run: fixture.run.id, change: .note("Note"))
        try linked.validate(run: fixture.run)

        let generating = try AuthorizationFixture(runState: .generating)
        let pending = try proposal(spaceID: generating.spaceID, run: generating.run.id, change: .note("Note"))
        #expect(throws: DomainValidationError.invalidState("run state")) { try pending.validate(run: generating.run) }
        #expect(throws: DomainValidationError.missingReference("analysis run")) {
            try linked.validate(run: generating.run)
        }
        for lifecycle in [LifecycleState.archived, .trashed(removedAt: Date(timeIntervalSince1970: 150))] {
            let inactive = try AuthorizationFixture(runState: .validated, runLifecycle: lifecycle)
            let stale = try proposal(spaceID: inactive.spaceID, run: inactive.run.id, change: .note("Note"))
            #expect(throws: DomainValidationError.invalidState("inactive run")) {
                try stale.validate(run: inactive.run)
            }
        }
        let budget = try proposal(
            spaceID: fixture.spaceID, run: fixture.run.id,
            target: .budget(.init(spaceID: fixture.spaceID, id: .init())), change: .note("Note"))
        #expect(throws: DomainValidationError.scopeMismatch) { try budget.validate(run: fixture.run) }
    }

    private func proposal(
        spaceID: SpaceID, run: EntityID<AnalysisRun> = .init(),
        target: ProposalTarget? = nil, change: ProposedChange,
        evidence: [ScopedReference<SourceEvidence>]? = nil
    ) throws -> AnalysisProposal {
        try AnalysisProposal(
            metadata: RecordMetadata(spaceID: spaceID, createdAt: Date(timeIntervalSince1970: 0)),
            run: .init(spaceID: spaceID, id: run),
            target: target ?? .event(.init(spaceID: spaceID, id: .init())),
            terms: .init(
                expectedRevision: .initial, change: change,
                evidence: evidence ?? [.init(spaceID: spaceID, id: .init())]))
    }
}
