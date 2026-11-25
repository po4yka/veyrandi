import CryptoKit
import Foundation
public import VeyrandiCore

public struct NativeOccurrenceApproval: Hashable, Sendable {
    public let spaceID: SpaceID
    public let plan: EntityID<RepeatingPayment>
    public let slot: FinancialDate
    public let record: EntityID<LedgerEvent>
    public let recordRevision: Revision
    public let planRevision: Revision
    public let previous: Occurrence?

    public static func receipt(
        of prepared: NativeOccurrencePrepared, before: LedgerBook, after: FinancialEngineRead
    ) throws -> Self {
        let book = after.ledger
        var created: LedgerEvent?
        var approved: RepeatingPaymentPlan?
        for operation in prepared.command.operations {
            if case .event(let value) = operation { created = value }
            if case .repeatingPayment(let value) = operation { approved = value }
        }
        guard let created, let approved,
            let entry = approved.occurrences.first(where: {
                $0.outcome == .actual(.init(spaceID: book.spaceID, id: created.id))
            }),
            let plan = book.planning.repeatingPayments.first(where: { $0.payment.id == approved.payment.id }),
            plan.occurrences.contains(where: { $0.id == entry.id && $0.outcome == entry.outcome }),
            let record = book.events.first(where: { $0.id == created.id }),
            let earlier = before.planning.repeatingPayments.first(where: { $0.payment.id == plan.payment.id }),
            record.metadata.revision == .initial,
            try plan.payment.metadata.revision == earlier.payment.metadata.revision.advanced()
        else { throw NativeOccurrenceCommands.ApprovalUndoRefusal.changed }
        let slot = entry.key.slot
        return .init(
            spaceID: book.spaceID, plan: plan.payment.id, slot: slot, record: record.id,
            recordRevision: record.metadata.revision, planRevision: plan.payment.metadata.revision,
            previous: earlier.occurrences.first { $0.key.slot == slot })
    }
}

extension NativeOccurrenceCommands {
    public enum ApprovalUndoRefusal: Error, Hashable { case changed }

    public static func undoApproval(
        _ approval: NativeOccurrenceApproval, read: FinancialEngineRead, stamp: NativeOccurrenceStamp
    ) throws -> NativeOccurrencePrepared {
        let book = read.ledger
        guard approval.spaceID == book.spaceID else { throw DomainValidationError.scopeMismatch }
        let reference = ScopedReference<LedgerEvent>(spaceID: book.spaceID, id: approval.record)
        guard let plan = book.planning.repeatingPayments.first(where: { $0.payment.id == approval.plan }),
            plan.payment.metadata.state.isActive, plan.payment.metadata.revision == approval.planRevision,
            let record = book.events.first(where: { $0.id == approval.record }),
            record.metadata.state.isActive, record.metadata.revision == approval.recordRevision,
            book.linkedRecords(of: record.id).isEmpty,
            let entry = plan.occurrences.first(where: { $0.key.slot == approval.slot }),
            entry.outcome == .actual(reference)
        else { throw ApprovalUndoRefusal.changed }
        var entries = plan.occurrences.filter { $0.id != entry.id }
        if let previous = approval.previous {
            if case .actual(let earlier) = previous.outcome,
                book.events.contains(where: { $0.id == earlier.id && $0.metadata.state.hasFinancialEffect })
            {
                throw ApprovalUndoRefusal.changed
            }
            entries.append(
                try Occurrence(id: entry.id, metadata: entry.metadata, key: entry.key, outcome: previous.outcome))
        }
        let next = try replacing(plan, occurrences: entries)
        let expected = [
            ExpectedLedgerRevision(target: .event(reference), revision: record.metadata.revision),
            ExpectedLedgerRevision(
                target: .repeatingPayment(.init(spaceID: book.spaceID, id: plan.payment.id)),
                revision: plan.payment.metadata.revision),
        ]
        let payload = [
            "approve-undo", plan.payment.id.rawValue.uuidString, record.id.rawValue.uuidString,
            String(record.metadata.revision.rawValue), String(plan.payment.metadata.revision.rawValue),
            stamp.deviceID.uuidString, String(stamp.instant.timeIntervalSinceReferenceDate),
        ]
        let digest = SHA256.hash(data: try JSONEncoder().encode(payload)).map { String(format: "%02x", $0) }.joined()
        let command = try LedgerCommand(
            identity: .init(operationID: stamp.operationID, payloadDigest: digest, expectedRevisions: expected),
            operations: [.trashEvents([record.id]), .repeatingPayment(next)], authorDeviceID: stamp.deviceID)
        _ = try book.applying(command, at: stamp.instant)
        return .init(command: command, expectedBasis: read.basis, undo: nil)
    }
}
