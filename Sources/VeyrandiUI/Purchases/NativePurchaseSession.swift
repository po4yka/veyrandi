import Foundation
public import Observation
public import SwiftUI
public import VeyrandiApplication
import VeyrandiCore

/// The purchase decisions of the mounted book. Each change saves the whole book with its revision; a conflict reads
/// the stored book again and keeps the person's input in the open form.
@MainActor @Observable
public final class NativePurchaseSession {
    public private(set) var book = NativePurchaseBook()
    public private(set) var loaded = false
    public private(set) var failed = false
    public private(set) var isSaving = false
    private let store: any NativePurchaseDecisionStore
    private let inbox: NativeWalletInbox?

    public init(store: any NativePurchaseDecisionStore, inbox: NativeWalletInbox?) {
        self.store = store
        self.inbox = inbox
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
            failed = true
            await load()
            return false
        }
    }

    /// Moves the payments that the Wallet intent saw into the book; the inbox is cleared only after a save.
    public func receiveWalletPayments() async {
        guard let inbox, loaded, let entries = try? inbox.read(), !entries.isEmpty else { return }
        var added = 0
        let saved = await update { book in added = NativeWalletInbox.merge(entries, into: &book) }
        if saved || added == 0 { try? inbox.clear() }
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
