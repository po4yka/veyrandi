import Foundation
import Testing
import VeyrandiCore
@testable import VeyrandiPersistence

@Suite("Ledger history archive format")
struct LedgerWireHistoryArchiveTests {
    @Test("Only a committed journal entry is archived")
    func uncommittedJournalEntryIsRefused() throws {
        let fixture = try NativeLedgerFixture()
        let command = try fixture.setup()
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let outcomes: [CommandOutcome] = [.unresolved("Synthetic interrupted save"), .rejected(.conflict)]
        for outcome in outcomes {
            let record = try LedgerCommandRecord(
                command: command,
                result: .init(
                    id: .init(command.identity.operationID), metadata: metadata, identity: command.identity,
                    outcome: outcome))
            #expect(throws: LedgerPersistenceError.invalidArchive) { try LedgerWireJournal(record) }
        }
        let committed = try LedgerCommandRecord(
            command: command,
            result: .init(
                id: .init(command.identity.operationID), metadata: metadata, identity: command.identity,
                outcome: .committed([.account(.init(spaceID: fixture.space, id: fixture.source.id))])))
        #expect(try WireArchiveJSON.roundTrip(LedgerWireJournal(committed)).value(units: units(fixture)) == committed)
    }

    @Test("An archived trash group that names one member twice is refused")
    func repeatedTrashMemberIsRefused() throws {
        let fixture = try NativeLedgerFixture()
        let event = try fixture.transfer()
        let space = fixture.space
        let members: [LedgerEntityReference] =
            [.event(.init(spaceID: space, id: event.id))]
            + event.content.components.map { .component(.init(spaceID: space, id: $0.id)) }
            + event.content.movements.map { .movement(.init(spaceID: space, id: $0.id)) }
        let group = try TrashGroup(
            metadata: .init(spaceID: space, createdAt: fixture.instant), members: Set(members),
            removedAt: fixture.instant, removalCommand: .init(spaceID: space, id: .init()))
        let entry = try LedgerTrashEntry(group: group, priorEvents: [event])
        let wire = LedgerWireTrash(entry)
        #expect(try WireArchiveJSON.roundTrip(wire).value(units: units(fixture)) == entry)
        let first = try WireArchiveJSON.object(try #require(wire.members.first))
        let damaged = try WireArchiveJSON.replacing(["members", "1"], with: first, in: wire)
        #expect(throws: LedgerPersistenceError.invalidArchive) { try damaged.value(units: units(fixture)) }
    }

    @Test("A detailed revision of each catalog and planning snapshot returns from the archive")
    func detailedRevisionSnapshotsReturnExactly() throws {
        let fixture = try NativeLedgerFixture()
        let space = fixture.space
        let metadata = try RecordMetadata(spaceID: space, createdAt: fixture.instant)
        let groceries = try VeyrandiCore.Category(metadata: metadata, name: "Groceries", color: .housing)
        let parent = ScopedReference<VeyrandiCore.Category>(spaceID: space, id: groceries.id)
        let target = try FundingTarget(
            metadata: metadata, name: "Trip", definition: .init(purpose: .goal, target: Money("300", currency: .eur)))
        let goal = try SavingsGoal(metadata: metadata, target: .init(spaceID: space, id: target.id))
        let allocation = try FundingAllocation(
            metadata: metadata, target: goal.target,
            assignment: .init(
                money: Money("100", currency: .eur),
                source: .accountUnit(.init(spaceID: space, id: fixture.sourceUnit.id))))
        let transfer = try fixture.transfer()
        let snapshots: [LedgerRevisionSnapshot] = try [
            .goal(goal), .fundingAllocation(allocation), .event(transfer.content, transfer.dates),
            .account(
                name: "Synthetic wallet", type: .cash, inclusion: .init(liquidFunding: true),
                expiry: FinancialDate(year: 2030, month: 1, day: 31)),
            .account(name: "Synthetic wallet", type: .cash, inclusion: .init(liquidFunding: true), expiry: nil),
            .unit(account: .init(spaceID: space, id: fixture.source.id), currency: .usd),
            .category(name: "Coffee", parent: parent, applicability: .both, icon: .plane, color: .travel),
            .category(name: "Salary", parent: nil, applicability: .income, icon: .tag, color: .housing),
            .counterparty(name: "Synthetic cafe", roles: [.merchant, .person]),
            .classification(amount: Money("12.30", currency: .eur), category: parent),
            .classification(amount: Money("4", currency: .eur), category: nil),
        ]
        for snapshot in snapshots {
            let record = try RevisionRecord(
                target: .category(parent), revision: Revision(2), command: .init(spaceID: space, id: .init()),
                authorDeviceID: fixture.device,
                detailedChange: .init(before: snapshot, after: snapshot, reason: "Synthetic review"))
            #expect(try WireArchiveJSON.roundTrip(LedgerWireRevision(record)).value(units: units(fixture)) == record)
        }
    }

    @Test("An archived snapshot with an unknown or repeated code is refused")
    func unknownSnapshotCodeIsRefused() throws {
        let fixture = try NativeLedgerFixture()
        let account = LedgerWireRevisionSnapshot(
            .account(name: "Synthetic wallet", type: .cash, inclusion: .init(liquidFunding: false), expiry: nil))
        let category = LedgerWireRevisionSnapshot(
            .category(name: "Coffee", parent: nil, applicability: .expense, icon: .tag, color: .housing))
        let counterparty = LedgerWireRevisionSnapshot(.counterparty(name: "Synthetic cafe", roles: [.merchant]))
        let damaged = try [
            WireArchiveJSON.replacing(["account", "_1"], with: "wallet", in: account),
            WireArchiveJSON.replacing(["category", "_2"], with: "neither", in: category),
            WireArchiveJSON.replacing(["category", "_3"], with: "no-icon", in: category),
            WireArchiveJSON.replacing(["category", "_4"], with: "no-color", in: category),
            WireArchiveJSON.replacing(["counterparty", "_1"], with: ["merchant", "landlord"], in: counterparty),
            WireArchiveJSON.replacing(["counterparty", "_1"], with: ["merchant", "merchant"], in: counterparty),
        ]
        for snapshot in damaged {
            #expect(throws: LedgerPersistenceError.invalidArchive) {
                try snapshot.value(units: units(fixture), space: fixture.space)
            }
        }
    }

    @Test("An archived snapshot that breaks a record rule is refused by that rule")
    func snapshotRecordRulesApplyOnDecode() throws {
        let fixture = try NativeLedgerFixture()
        let space = fixture.space
        let account = LedgerWireRevisionSnapshot(
            .account(name: "Synthetic wallet", type: .cash, inclusion: .init(liquidFunding: true), expiry: nil))
        let credit = try WireArchiveJSON.replacing(["account", "_1"], with: "credit", in: account)
        #expect(throws: DomainValidationError.invalidValue("account liquid funding")) {
            try credit.value(units: units(fixture), space: space)
        }
        let classification = LedgerWireRevisionSnapshot(
            .classification(
                amount: try Money("12.30", currency: .eur), category: .init(spaceID: space, id: .init())))
        let foreign = try WireArchiveJSON.replacing(
            ["classification", "_1", "space"], with: UUID().uuidString, in: classification)
        #expect(throws: DomainValidationError.scopeMismatch) { try foreign.value(units: units(fixture), space: space) }
        let zero = try WireArchiveJSON.replacing(
            ["classification", "_0", "amount"], with: "0", in: classification)
        #expect(throws: DomainValidationError.invalidValue("positive money required")) {
            try zero.value(units: units(fixture), space: space)
        }
        let fraction = try WireArchiveJSON.replacing(
            ["classification", "_0", "amount"], with: "12.305", in: classification)
        #expect(throws: DomainValidationError.precisionLoss) { try fraction.value(units: units(fixture), space: space) }
        let opening = LedgerWireRevisionSnapshot(
            .opening(try Money("10", currency: .eur), try FinancialDate(year: 2026, month: 1, day: 1)))
        let fine = try WireArchiveJSON.replacing(["opening", "_0", "amount"], with: "10.005", in: opening)
        #expect(throws: DomainValidationError.precisionLoss) { try fine.value(units: units(fixture), space: space) }
    }

    private func units(_ fixture: NativeLedgerFixture) -> [UUID: AccountUnit] {
        [
            fixture.sourceUnit.id.rawValue: fixture.sourceUnit,
            fixture.destinationUnit.id.rawValue: fixture.destinationUnit,
        ]
    }
}
