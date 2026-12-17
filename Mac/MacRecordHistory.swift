import Foundation
import Observation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

@MainActor @Observable
final class MacRecordHistory {
    typealias IDs = Set<EntityID<LedgerEvent>>
    struct Action {
        let command: LedgerCommand
        let basis: CalculationReadBasis
        let instant: Date
        let ids: IDs
    }

    private final class Step {
        let store: UUID
        let prior: [LedgerEvent]
        var expected: [LedgerEvent]
        let name: LocalizedStringResource

        init(store: UUID, prior: [LedgerEvent], expected: [LedgerEvent], name: LocalizedStringResource) {
            self.store = store
            self.prior = prior
            self.expected = expected
            self.name = name
        }

        func reversal(_ read: FinancialEngineRead, device: UUID) throws -> Action {
            let book = read.ledger
            guard store == read.basis.storeID, !expected.isEmpty,
                expected.allSatisfy({ book.event(id: $0.id) == $0 })
            else { throw DomainValidationError.conflict }
            let ids = Set(expected.map(\.id))
            let command: LedgerCommand
            let instant = Date()
            if let group = NativeRecordUndo.trashGroup(of: ids, in: book) {
                guard book.trash.contains(where: { $0.group.id == group.id && $0.snapshots.isEmpty }) else {
                    throw DomainValidationError.conflict
                }
                command = try NativeRecordActions.restore(
                    group, book: book, deviceID: device, operationID: UUID(), at: instant)
            } else if prior.isEmpty || prior.allSatisfy({ !$0.metadata.state.isActive }) {
                command = try NativeRecordActions.trash(
                    ids.map { .init(spaceID: book.spaceID, id: $0) }, book: book,
                    deviceID: device, operationID: UUID(), at: instant)
                guard case .trashEvents(let removed, let snapshots) = command.operations.first,
                    removed == ids, snapshots.isEmpty
                else {
                    throw DomainValidationError.conflict
                }
            } else {
                let changes = try expected.map { event in
                    guard let before = prior.first(where: { $0.id == event.id }) else {
                        throw DomainValidationError.conflict
                    }
                    return (edited: event, prior: before)
                }
                command = try NativeRecordActions.revertEdits(
                    changes, book: book, deviceID: device, operationID: UUID(), at: instant)
            }
            return Action(command: command, basis: read.basis, instant: instant, ids: ids)
        }
    }

    @ObservationIgnored private let steps = NSHashTable<Step>.weakObjects()
    private var applying = false
    var failed = false
    var locale = Locale(identifier: "en")

    func register(_ draft: NativeEntryDraft, ledger: MacLedger, manager: UndoManager?) {
        guard let read = ledger.read, let saved = read.ledger.event(id: draft.eventID),
            let prepared = draft.prepared,
            read.hasAcceptedReceipt(for: prepared.command, from: prepared.basis),
            read.basis.storeGeneration.rawValue > prepared.basis.storeGeneration.rawValue,
            read.basis.storeGeneration.rawValue - prepared.basis.storeGeneration.rawValue == 1
        else { return }
        let step = Step(
            store: read.basis.storeID, prior: [draft.original].compactMap { $0 }, expected: [saved],
            name: draft.original == nil ? "Add record" : "Edit record")
        register(step, ledger: ledger, manager: manager)
    }

    private func register(_ step: Step, ledger: MacLedger, manager: UndoManager?) {
        steps.add(step)
        manager?.registerUndo(withTarget: self) { [weak manager, weak ledger] history in
            guard let ledger, let manager else { return }
            history.reverse(step, ledger: ledger, manager: manager)
        }
        manager?.setActionName(actionName(step.name))
    }

    func actionName(_ name: LocalizedStringResource) -> String {
        var resource = name
        resource.locale = locale
        return String(localized: resource)
    }

    static func name(of command: LedgerCommand) -> LocalizedStringResource {
        switch command.operations.first {
        case .trashEvents?: "Move to Trash"
        case .restore?: "Restore"
        default: "Change records"
        }
    }

    private func reverse(_ step: Step, ledger: MacLedger, manager: UndoManager) {
        guard !applying, ledger.canSave, let read = ledger.read, let session = ledger.session else {
            failed = true
            return
        }
        do {
            let action = try step.reversal(read, device: session.deviceID)
            let inverse = Step(store: step.store, prior: step.expected, expected: [], name: step.name)
            register(inverse, ledger: ledger, manager: manager)
            applying = true
            Task {
                defer { applying = false }
                guard await commit(action, ledger: ledger), let book = ledger.read?.ledger else {
                    manager.removeAllActions(withTarget: self)
                    return
                }
                inverse.expected = action.ids.compactMap { book.event(id: $0) }
                for item in steps.allObjects where item.store == step.store && item !== inverse {
                    item.expected = item.expected.map { previous in
                        guard step.prior.contains(previous), let current = book.event(id: previous.id) else {
                            return previous
                        }
                        return current
                    }
                }
            }
        } catch { failed = true }
    }

    func apply(_ action: Action, ledger: MacLedger, manager: UndoManager?) async -> Bool {
        guard !applying, let book = ledger.read?.ledger else { return false }
        applying = true
        defer { applying = false }
        guard await commit(action, ledger: ledger), let accepted = ledger.read?.ledger else { return false }
        if case .restore(let group) = action.command.operations.first,
            book.trash.contains(where: { $0.group.id == group && !$0.snapshots.isEmpty })
        {
            return true
        }
        let step = Step(
            store: action.basis.storeID, prior: action.ids.compactMap { book.event(id: $0) },
            expected: action.ids.compactMap { accepted.event(id: $0) }, name: Self.name(of: action.command))
        register(step, ledger: ledger, manager: manager)
        return true
    }

    private func commit(_ action: Action, ledger: MacLedger) async -> Bool {
        guard ledger.canSave, let session = ledger.session, session.financialRead?.basis == action.basis else {
            failed = true
            return false
        }
        var accepted = false
        await ledger.changeRecords {
            accepted = await session.commitOnce(action.command, expectedBasis: action.basis, at: action.instant)
            if session.failure == .unknownOutcome {
                ledger.entrySession?.recover(action.command.identity.operationID, in: session)
            }
            return accepted
        }
        failed = !accepted
        return accepted
    }
}
