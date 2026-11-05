import Foundation
public import Observation
public import SwiftUI
public import VeyrandiApplication
public import VeyrandiCore

/// Why the last load or save of the life book did not complete.
public enum NativeLifeSessionFailure: Hashable, Sendable {
    /// The book could not be read.
    case load
    /// Another change was saved first. The session read the stored book again; nothing of this change was kept.
    case conflict
    /// The save failed. The session read the stored book again; nothing of this change was kept.
    case save
}

/// The life tools of the mounted book. Each change saves the whole book with its revision; a conflict or a failed
/// save reads the stored book again, so the open form keeps the person's input and can retry.
@MainActor @Observable
public final class NativeLifeSession {
    /// Nil until the first read completes.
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

    /// Asks for notification permission. True without a scheduler, because no system reminder is planned then.
    public func requestReminderPermission() async -> Bool {
        await reminders?.requestPermission() ?? true
    }

    /// Replaces the system warranty reminders when the planned ones changed. A failed replace tries again next time.
    public func rescheduleReminders(today: FinancialDate) async {
        guard let reminders, let book,
            let requests = try? NativeOwnedItems.reminderRequests(book, today: today), requests != scheduled
        else { return }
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

    /// Applies a change and saves it. Returns false when no book is loaded, a save is running, the change throws or
    /// makes the book invalid, or the save fails.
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
