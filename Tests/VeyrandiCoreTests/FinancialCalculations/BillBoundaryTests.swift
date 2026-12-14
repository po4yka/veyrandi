import Foundation
import Testing
import VeyrandiCore

@Suite struct BillBoundaryTests {
    @Test func removedShareIsIgnoredBeforeParticipantResolution() throws {
        let fixture = try BillBoundaryFixture()
        let removed = try BillShare(
            metadata: fixture.removed, bill: fixture.billRef,
            definition: .init(
                participant: .init(spaceID: fixture.space, id: EntityID<BillParticipant>()),
                amount: Money("7", currency: .usd), personal: false))
        let result = try LifeCalculationEngine.bill(
            fixture.read(shares: fixture.shares + [removed]),
            currentReadBasis: fixture.base.basis)
        #expect(result.value?.receivable.value == (try ExactRational(ExactDecimal("40"))))
    }

    @Test func removedSettlementIsIgnoredBeforeShareResolution() throws {
        let fixture = try BillBoundaryFixture()
        let settlement = try BillSettlement(
            metadata: fixture.removed,
            share: .init(spaceID: fixture.space, id: EntityID<BillShare>()), date: fixture.base.day,
            amount: Money("7", currency: .usd),
            kind: .received(.init(spaceID: fixture.space, id: EntityID<EventComponent>())))
        let result = try LifeCalculationEngine.bill(
            fixture.read(settlements: [settlement]),
            currentReadBasis: fixture.base.basis)
        #expect(result.value?.receivable.value == (try ExactRational(ExactDecimal("40"))))
    }

    @Test func participantCounterpartyMustResolve() throws {
        let fixture = try BillBoundaryFixture()
        let participant = try BillParticipant(
            id: fixture.guest.id, metadata: fixture.base.metadata,
            bill: fixture.billRef, name: "Guest",
            counterparty: .init(spaceID: fixture.space, id: EntityID<Counterparty>()))
        #expect(throws: DomainValidationError.missingReference("bill counterparty")) {
            try LifeCalculationEngine.bill(
                fixture.read(participants: [fixture.owner, participant]),
                currentReadBasis: fixture.base.basis)
        }
    }

    @Test func shareReceivableMustResolve() throws {
        let fixture = try BillBoundaryFixture()
        let share = try BillShare(
            id: fixture.shared.id, metadata: fixture.base.metadata, bill: fixture.billRef,
            definition: .init(
                participant: fixture.shared.participant, amount: fixture.shared.amount, personal: false,
                receivable: .init(spaceID: fixture.space, id: EntityID<Debt>())))
        #expect(throws: DomainValidationError.missingReference("bill receivable")) {
            try LifeCalculationEngine.bill(
                fixture.read(shares: [fixture.personal, share]),
                currentReadBasis: fixture.base.basis)
        }
    }

    @Test func receivedForgivenAndDisputedRemainSeparateAndRetainRead() throws {
        let fixture = try BillBoundaryFixture()
        let actual = try EventComponent(
            metadata: fixture.base.metadata, purpose: .debtPrincipal,
            amount: Money("10", currency: .usd))
        let movement = try AccountMovement(
            metadata: fixture.base.metadata,
            component: .init(spaceID: fixture.space, id: actual.id), unit: fixture.base.unit, amount: actual.amount)
        let event = try LedgerEvent(
            metadata: fixture.base.metadata,
            dates: .init(financialDate: fixture.base.day, recordedAt: Date(timeIntervalSince1970: 0)),
            content: .init(components: [actual], movements: [movement]))
        let old = fixture.source.ledger
        let ledger = try LedgerBook(
            spaceID: fixture.space, accounts: old.accounts, units: old.units,
            openings: old.openings, events: old.events + [event])
        let source = try FinancialLedgerRead(context: fixture.source.context, ledger: ledger)
        let share = ScopedReference(spaceID: fixture.space, id: fixture.shared.id)
        let settlements = try [
            BillSettlement(
                metadata: fixture.base.metadata, share: share, date: fixture.base.day,
                amount: actual.amount, kind: .received(.init(spaceID: fixture.space, id: actual.id))),
            BillSettlement(
                metadata: fixture.base.metadata, share: share, date: fixture.base.day,
                amount: Money("5", currency: .usd), kind: .forgiven(reason: "Agreement")),
            BillSettlement(
                metadata: fixture.base.metadata, share: share, date: fixture.base.day,
                amount: Money("8", currency: .usd), kind: .disputed),
        ]
        let read = fixture.read(settlements: settlements, source: source)
        let result = try LifeCalculationEngine.bill(read, currentReadBasis: fixture.base.basis)
        let summary = try #require(result.value)
        let row = try #require(summary.participants.first { !$0.personal })
        #expect(summary.read == read)
        #expect(summary.personalCost.value == (try ExactRational(ExactDecimal("60"))))
        #expect(summary.receivable.value == (try ExactRational(ExactDecimal("25"))))
        #expect(row.received.value == (try ExactRational(ExactDecimal("10"))))
        #expect(row.forgiven.value == (try ExactRational(ExactDecimal("5"))))
        #expect(row.disputed.value == (try ExactRational(ExactDecimal("8"))))
    }

    @Test(arguments: ["owed", "currency", "removed", "cap"])
    func receivableMustBeEffectiveAndCoverItsNativeShares(_ invalid: String) throws {
        let fixture = try BillBoundaryFixture()
        let debt = try Debt(
            metadata: invalid == "removed" ? fixture.removed : fixture.base.metadata,
            definition: .init(
                name: "Receivable", direction: invalid == "owed" ? .owed : .receivable,
                principal: Money(invalid == "cap" ? "39" : "40", currency: invalid == "currency" ? .eur : .usd)))
        let share = try fixture.linkedShare(debt, participant: fixture.guest, amount: "40")
        #expect(throws: DomainValidationError.self) {
            try LifeCalculationEngine.bill(
                fixture.read(shares: [fixture.personal, share], debts: [debt]),
                currentReadBasis: fixture.base.basis)
        }
    }

    @Test func oneReceivableCannotCoverTwoSharesBeyondPrincipal() throws {
        let fixture = try BillBoundaryFixture()
        let debt = try Debt(
            metadata: fixture.base.metadata,
            definition: .init(name: "Shared receivable", direction: .receivable, principal: Money("70", currency: .usd))
        )
        let second = try BillParticipant(metadata: fixture.base.metadata, bill: fixture.billRef, name: "Second guest")
        let personal = try BillShare(
            metadata: fixture.base.metadata, bill: fixture.billRef,
            definition: .init(
                participant: fixture.personal.participant, amount: Money("20", currency: .usd), personal: true))
        let shares = try [
            personal, fixture.linkedShare(debt, participant: fixture.guest, amount: "40"),
            fixture.linkedShare(debt, participant: second, amount: "40"),
        ]
        #expect(throws: DomainValidationError.outOfRange("bill receivable coverage")) {
            try LifeCalculationEngine.bill(
                fixture.read(
                    shares: shares,
                    participants: [fixture.owner, fixture.guest, second], debts: [debt]),
                currentReadBasis: fixture.base.basis)
        }
    }

    @Test func validReceivableIsCapturedWithoutDoubleCounting() throws {
        let fixture = try BillBoundaryFixture()
        let debt = try Debt(
            metadata: fixture.base.metadata,
            definition: .init(name: "Receivable", direction: .receivable, principal: Money("40", currency: .usd)))
        let read = fixture.read(
            shares: [fixture.personal, try fixture.linkedShare(debt, participant: fixture.guest, amount: "40")],
            debts: [debt])
        let result = try LifeCalculationEngine.bill(read, currentReadBasis: fixture.base.basis)
        #expect(result.value?.read.debts == [debt])
        #expect(result.value?.receivable.value == (try ExactRational(ExactDecimal("40"))))
        #expect(
            result.context.inputs.contains {
                $0.reference.matches(reference: ScopedReference(spaceID: fixture.space, id: debt.id))
            })
    }

    @Test(arguments: [true, false])
    func counterpartyLifecycleIsResolvedFromCapturedCatalog(_ removed: Bool) throws {
        let fixture = try BillBoundaryFixture()
        let archived = try RecordMetadata(
            spaceID: fixture.space, createdAt: fixture.base.metadata.createdAt, state: .archived)
        let party = try Counterparty(metadata: removed ? fixture.removed : archived, name: "Guest")
        let participant = try BillParticipant(
            id: fixture.guest.id, metadata: fixture.base.metadata,
            bill: fixture.billRef, name: "Guest", counterparty: .init(spaceID: fixture.space, id: party.id))
        let old = fixture.source.ledger
        let ledger = try LedgerBook(
            spaceID: fixture.space, accounts: old.accounts, units: old.units,
            openings: old.openings, events: old.events, catalog: .init(counterparties: [party]))
        let source = try FinancialLedgerRead(context: fixture.source.context, ledger: ledger)
        let read = fixture.read(participants: [fixture.owner, participant], source: source)
        if removed {
            #expect(throws: DomainValidationError.missingReference("bill counterparty")) {
                try LifeCalculationEngine.bill(read, currentReadBasis: fixture.base.basis)
            }
        } else {
            let result = try LifeCalculationEngine.bill(read, currentReadBasis: fixture.base.basis)
            #expect(
                result.context.inputs.contains {
                    $0.reference.matches(reference: ScopedReference(spaceID: fixture.space, id: party.id))
                })
        }
    }

    @Test func activeSettlementCannotResolveMissingShare() throws {
        let fixture = try BillBoundaryFixture()
        let settlement = try BillSettlement(
            metadata: fixture.base.metadata,
            share: .init(spaceID: fixture.space, id: EntityID<BillShare>()), date: fixture.base.day,
            amount: Money("7", currency: .usd), kind: .forgiven(reason: "Agreement"))
        #expect(throws: DomainValidationError.invalidValue("bill settlement share")) {
            try LifeCalculationEngine.bill(
                fixture.read(settlements: [settlement]), currentReadBasis: fixture.base.basis)
        }
    }

}

private struct BillBoundaryFixture {
    let base: FinancialEngineFixture
    let source: FinancialLedgerRead
    let bill: SplitBill
    let owner: BillParticipant
    let guest: BillParticipant
    let personal: BillShare
    let shared: BillShare
    let removed: RecordMetadata
    var space: SpaceID { base.metadata.spaceID }
    var billRef: ScopedReference<SplitBill> { .init(spaceID: space, id: bill.id) }
    var shares: [BillShare] { [personal, shared] }

    init() throws {
        let life = try LifeCalculationFixture()
        base = life.base
        let expense = try base.expense("100")
        source = try life.source([expense])
        bill = try .init(
            metadata: base.metadata, name: "Synthetic bill",
            actual: .init(spaceID: base.metadata.spaceID, id: #require(expense.components.first).id),
            total: Money("100", currency: .usd))
        let ref = ScopedReference(spaceID: base.metadata.spaceID, id: bill.id)
        owner = try .init(metadata: base.metadata, bill: ref, name: "Owner")
        guest = try .init(metadata: base.metadata, bill: ref, name: "Guest")
        personal = try .init(
            metadata: base.metadata, bill: ref,
            definition: .init(
                participant: .init(spaceID: base.metadata.spaceID, id: owner.id),
                amount: Money("60", currency: .usd), personal: true))
        shared = try .init(
            metadata: base.metadata, bill: ref,
            definition: .init(
                participant: .init(spaceID: base.metadata.spaceID, id: guest.id),
                amount: Money("40", currency: .usd), personal: false))
        removed = try .init(
            spaceID: base.metadata.spaceID, createdAt: base.metadata.createdAt,
            state: .trashed(removedAt: base.metadata.createdAt))
    }

    func linkedShare(_ debt: Debt, participant: BillParticipant, amount: String) throws -> BillShare {
        try .init(
            metadata: base.metadata, bill: billRef,
            definition: .init(
                participant: .init(spaceID: space, id: participant.id), amount: Money(amount, currency: .usd),
                personal: false,
                receivable: .init(spaceID: space, id: debt.id)))
    }

    func read(
        shares: [BillShare]? = nil, settlements: [BillSettlement] = [],
        participants: [BillParticipant]? = nil, debts: [Debt] = [], source: FinancialLedgerRead? = nil
    ) -> BillCalculationRead {
        .init(
            source: source ?? self.source, bill: bill,
            parties: .init(participants: participants ?? [owner, guest], debts: debts),
            shares: shares ?? self.shares, settlements: settlements)
    }
}
