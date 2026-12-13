import Foundation
import Observation
import VeyrandiApplication
import VeyrandiCore

@MainActor @Observable
final class MacEntrySession {
    private let commands: NativeBookCommands
    private let deviceID: UUID
    private(set) var pendingEntry: NativeReviewedLedgerCommand?

    init(mount: MacBookStore.Mount, deviceID: UUID) {
        commands = mount.commands
        self.deviceID = deviceID
        pendingEntry = mount.pending
    }

    func saveAccount(in read: FinancialEngineRead, name: String, opening: Money) async throws -> FinancialEngineRead {
        try await commit(read) { read, device, instant, day in
            guard read.ledger.accounts.isEmpty else { throw DomainValidationError.conflict }
            return try NativeAccountSetup().command(
                .init(name: name, type: .bank, opening: opening, date: day),
                spaceID: read.ledger.spaceID, deviceID: device, instant: instant)
        }
    }

    func saveExpense(in read: FinancialEngineRead, amount: Money, note: String, source: ScopedReference<AccountUnit>)
        async throws -> FinancialEngineRead
    {
        try await commit(read) { read, device, instant, day in
            try source.require(spaceID: read.ledger.spaceID)
            var draft = NativeEntryDraft(spaceID: read.ledger.spaceID, date: day)
            draft.source = source
            draft.note = note
            return try NativeEntryPreparation.prepare(
                draft, amounts: .init(amount: amount), read: read, deviceID: device, instant: instant
            ).command
        }
    }

    private func commit(
        _ read: FinancialEngineRead,
        _ makeCommand: (FinancialEngineRead, UUID, Date, FinancialDate) throws -> LedgerCommand
    ) async throws -> FinancialEngineRead {
        guard pendingEntry == nil else {
            throw DomainValidationError.conflict
        }
        let instant = Date()
        guard let day = try DomainTimeZone.day(of: instant, in: TimeZone.current) else {
            throw DomainValidationError.invalidValue("financial date")
        }
        let command = try makeCommand(read, deviceID, instant, day)
        let review = try NativeReviewedLedgerCommand(command: command, source: read, preparedAt: instant)
        do {
            return try await executeEntry(review, at: instant)
        } catch {
            pendingEntry = review
            throw error
        }
    }

    private func executeEntry(
        _ review: NativeReviewedLedgerCommand, at instant: Date
    ) async throws -> FinancialEngineRead {
        try await commands.retainEntry(review)
        switch await commands.commit(review, at: instant) {
        case .accepted(let accepted):
            return accepted
        case .rejected(_, let error):
            throw error
        case .changedAuthority, .unknown:
            throw DomainValidationError.conflict
        }
    }

    func resolve(_ entry: NativeReviewedLedgerCommand, discard: Bool) async throws -> NativeReviewedCommandAbandonment {
        guard pendingEntry == entry else { throw DomainValidationError.conflict }
        let result: NativeReviewedCommandAbandonment
        if discard {
            result = try await commands.settleEntry(entry, at: Date())
        } else {
            let accepted = try await executeEntry(entry, at: Date())
            result = .init(read: accepted, disposition: .saved)
        }
        pendingEntry = try await commands.pendingEntry(in: result.read)
        return result
    }
}
