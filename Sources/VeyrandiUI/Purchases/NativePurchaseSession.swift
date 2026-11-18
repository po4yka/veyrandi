import Foundation
public import Observation
public import SwiftUI
public import VeyrandiApplication
public import VeyrandiCore

/// The purchase decisions of the mounted book. Each change saves the whole book with its revision; a conflict reads
/// the stored book again and keeps the person's input in the open form.
@MainActor @Observable
public final class NativePurchaseSession {
    public private(set) var book = NativePurchaseBook()
    public private(set) var loaded = false
    /// True after a read that failed, and after a save that failed until the next change saves.
    public private(set) var failed = false
    public private(set) var isSaving = false
    private let store: any NativePurchaseDecisionStore
    private let inbox: NativeWalletInbox?
    private let spaceID: UUID
    private let reminders: (any NativePurchaseReminderScheduler)?
    private var scheduled: [NativePurchaseReminderRequest]?

    public init(
        store: any NativePurchaseDecisionStore, inbox: NativeWalletInbox?, spaceID: UUID,
        reminders: (any NativePurchaseReminderScheduler)? = nil
    ) {
        self.store = store
        self.inbox = inbox
        self.spaceID = spaceID
        self.reminders = reminders
    }

    /// Replaces the system reminders when the planned reminders change. It never asks for permission.
    public func reschedule(
        ledger: LedgerBook, currency: NativeCurrencyPreferences?, today: FinancialDate
    ) async {
        guard loaded, let reminders,
            let requests = try? NativePurchaseReminders.requests(
                ledger: ledger, book: book, reportingCurrency: currency?.reportingCurrency,
                rates: currency?.activeRates ?? [], today: today),
            requests != scheduled
        else { return }
        // Remember the plan only when it was scheduled; without permission, a later call tries again.
        scheduled = await reminders.replace(requests) ? requests : nil
    }

    public func load() async {
        do {
            book = try await store.read()
            loaded = true
            failed = false
        } catch {
            failed = true
        }
    }

    /// Applies a change and saves it. Returns false when the change is invalid or the save fails.
    @discardableResult
    public func update(_ change: (inout NativePurchaseBook) throws -> Void) async -> Bool {
        guard loaded, !isSaving else { return false }
        var next = book
        do { try change(&next) } catch { return false }
        isSaving = true
        defer { isSaving = false }
        do {
            book = try await store.save(next, expectedRevision: book.revision)
            failed = false
            return true
        } catch {
            // The reload brings the stored book back, but the change was not kept. The failure stays until the next
            // change saves, so a page can say so; a good reload alone does not clear it.
            await load()
            failed = true
            return false
        }
    }

    /// Moves the payments of this book from the inbox into the book; they leave the inbox only after a save.
    public func receiveWalletPayments() async {
        guard let inbox, loaded, let entries = try? inbox.read(), !entries.isEmpty else { return }
        // Payments of another book wait in the inbox until that book is open.
        let mine = entries.filter { NativeWalletInbox.belongs($0, to: spaceID) }
        guard !mine.isEmpty else { return }
        var added = 0
        var merged = false
        let saved = await update { book in
            added = NativeWalletInbox.merge(mine, into: &book)
            merged = true
        }
        // An update that did not run (another save was in progress) keeps the payments in the inbox.
        // Read again before writing back, so a payment that arrived meanwhile stays.
        guard saved || (merged && added == 0), let current = try? inbox.read() else { return }
        try? inbox.keep(current.filter { !mine.contains($0) })
    }
}

private struct NativePurchaseSessionKey: EnvironmentKey {
    static let defaultValue: NativePurchaseSession? = nil
}

extension EnvironmentValues {
    public var nativePurchases: NativePurchaseSession? {
        get { self[NativePurchaseSessionKey.self] }
        set { self[NativePurchaseSessionKey.self] = newValue }
    }
}

extension View {
    public func nativePurchases(_ session: NativePurchaseSession?) -> some View {
        environment(\.nativePurchases, session)
    }
}
