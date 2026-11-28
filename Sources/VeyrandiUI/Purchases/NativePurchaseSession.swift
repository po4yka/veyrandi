import Foundation
public import Observation
public import SwiftUI
public import VeyrandiApplication
public import VeyrandiCore

@MainActor @Observable
public final class NativePurchaseSession {
    public private(set) var book = NativePurchaseBook()
    public private(set) var loaded = false
    public private(set) var failed = false
    public var isSaving: Bool { updating || holding }
    private var updating = false
    private var holding = false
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

    public func reschedule(
        ledger: LedgerBook, currency: NativeCurrencyPreferences?, today: FinancialDate
    ) async {
        guard loaded, let reminders else { return }
        let requests: [NativePurchaseReminderRequest]
        do {
            requests = try NativePurchaseReminders.requests(
                ledger: ledger, book: book, reportingCurrency: currency?.reportingCurrency,
                rates: currency?.activeRates ?? [], today: today)
        } catch {
            NativeFailureLog.record("purchase reminder requests", error)
            return
        }
        guard requests != scheduled else { return }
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

    @discardableResult
    public func update(_ change: (inout NativePurchaseBook) throws -> Void) async -> Bool {
        guard loaded, !updating else { return false }
        var next = book
        do { try change(&next) } catch { return false }
        updating = true
        defer { updating = false }
        do {
            book = try await store.save(next, expectedRevision: book.revision)
            failed = false
            return true
        } catch {
            await load()
            failed = true
            return false
        }
    }

    func holdingSave(_ work: () async -> Bool) async -> Bool {
        guard !isSaving else { return false }
        holding = true
        defer { holding = false }
        return await work()
    }

    public func receiveWalletPayments() async {
        guard let inbox, loaded, !holding, let entries = readInbox(inbox), !entries.isEmpty else { return }
        let mine = entries.filter { NativeWalletInbox.belongs($0, to: spaceID) }
        guard !mine.isEmpty else { return }
        var added = 0
        var merged = false
        let saved = await update { book in
            added = NativeWalletInbox.merge(mine, into: &book)
            merged = true
        }
        guard saved || (merged && added == 0), let current = readInbox(inbox) else { return }
        do {
            try inbox.keep(current.filter { !mine.contains($0) })
        } catch {
            NativeFailureLog.record("wallet inbox keep", error)
        }
    }

    private func readInbox(_ inbox: NativeWalletInbox) -> [NativeWalletInboxEntry]? {
        do {
            return try inbox.read()
        } catch {
            NativeFailureLog.record("wallet inbox read", error)
            return nil
        }
    }

    func notSpentTotals() -> [Money]? {
        do {
            return try NativeWaitDecisions.notSpent(book.waits)
        } catch {
            NativeFailureLog.record("purchase not spent totals", error)
            return nil
        }
    }

    func movedTotals(ledger: LedgerBook) -> [Money]? {
        do {
            return try NativePurchaseReminders.moved(book.waits, ledger: ledger)
        } catch {
            NativeFailureLog.record("purchase moved totals", error)
            return nil
        }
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
