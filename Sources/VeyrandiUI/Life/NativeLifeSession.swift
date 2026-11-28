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
        guard let reminders, let book else { return }
        let requests: [NativeWarrantyReminderRequest]
        do {
            requests = try NativeOwnedItems.reminderRequests(book, today: today)
        } catch {
            NativeFailureLog.record("Owned item reminder requests", error)
            return
        }
        guard requests != scheduled else { return }
        scheduled = await reminders.replace(requests) ? requests : nil
    }

    public func load() async {
        do {
            book = try await store.read()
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
        isSaving = true
        defer { isSaving = false }
        do {
            book = try await store.save(next, expectedRevision: current.revision)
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

private struct NativeLifeSessionKey: EnvironmentKey {
    static let defaultValue: NativeLifeSession? = nil
}

extension EnvironmentValues {
    public var nativeLifeSession: NativeLifeSession? {
        get { self[NativeLifeSessionKey.self] }
        set { self[NativeLifeSessionKey.self] = newValue }
    }
}

extension View {
    public func nativeLife(_ session: NativeLifeSession?) -> some View {
        environment(\.nativeLifeSession, session)
    }
}
