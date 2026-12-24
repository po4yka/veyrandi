public import Observation
public import SwiftUI
public import VeyrandiApplication
public import VeyrandiCore

public enum NativeLifeSessionFailure: Hashable, Sendable {
    case load
    case conflict
    case save
}

@MainActor @Observable
public final class NativeLifeSession {
    public private(set) var book: NativeLifeBook?
    public private(set) var failure: NativeLifeSessionFailure?
    public private(set) var isSaving = false
    private let store: any NativeLifeBookStore
    private let reminders: (any NativeWarrantyReminderScheduler)?
    private var scheduled: [NativeWarrantyReminderRequest]?

    public init(store: any NativeLifeBookStore, reminders: (any NativeWarrantyReminderScheduler)? = nil) {
        self.store = store
        self.reminders = reminders
    }

    public func requestReminderPermission() async -> Bool {
        await reminders?.requestPermission() ?? true
    }

    public func rescheduleReminders(today: FinancialDate) async {
        guard let reminders, let book,
            let requests = NativeOwnedItems.reminderRequestsIfAvailable(book, today: today), requests != scheduled
        else { return }
        scheduled = await reminders.replace(requests) ? requests : nil
    }

    public func load() async {
        do {
            let read = try await store.read()
            if read.revision >= book?.revision ?? read.revision { book = read }
            failure = nil
        } catch {
            failure = .load
        }
    }

    @discardableResult
    public func update(_ change: (inout NativeLifeBook) throws -> Void) async -> Bool {
        guard let current = book, !isSaving else { return false }
        var next = current
        do {
            try change(&next)
            try next.validate()
        } catch { return false }
        return await persist { try await store.save(next, expectedRevision: current.revision) }
    }

    func savePlan(
        _ plan: NativePlan, replacing previous: NativePlan, funding: NativePlanFundingPrepared?,
        ledger: NativeLedgerSession, at instant: Date
    ) async -> Bool {
        guard let current = book, !isSaving else { return false }
        return await persist {
            guard plan.id == previous.id, let index = current.plans.firstIndex(of: previous) else {
                throw DomainValidationError.conflict
            }
            if let funding {
                guard let store = store as? any NativeFundedPlanStore else { throw DomainValidationError.conflict }
                return try await ledger.saveFundedPlan(
                    plan, revision: current.revision, funding: funding, at: instant, store: store)
            }
            var next = current
            next.plans[index] = plan
            try next.validate()
            return try await store.save(next, expectedRevision: current.revision)
        }
    }

    private func persist(_ write: () async throws -> NativeLifeBook) async -> Bool {
        isSaving = true
        defer { isSaving = false }
        do {
            book = try await write()
            failure = nil
            return true
        } catch {
            let reason: NativeLifeSessionFailure = (error as? DomainValidationError) == .conflict ? .conflict : .save
            await load()
            if failure == nil { failure = reason }
            return false
        }
    }
}

extension EnvironmentValues {
    @Entry public var nativeLifeSession: NativeLifeSession?
    @Entry public var nativeOwnLifeSession: NativeLifeSession?
}

extension View {
    public func nativeLife(_ session: NativeLifeSession?, own: NativeLifeSession?) -> some View {
        environment(\.nativeLifeSession, session).environment(\.nativeOwnLifeSession, own)
    }
}
