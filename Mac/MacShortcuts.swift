import Foundation
import os
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

enum NativeAutomationCatalogStore {
    struct Value: Sendable {
        let catalog: NativeAutomationCatalog
        let snapshot: SystemSurfaceSnapshot
    }
    private static let value = OSAllocatedUnfairLock<Value?>(initialState: nil)
    static func read() -> NativeAutomationCatalog? { value.withLock { $0?.catalog } }
    static var snapshot: SystemSurfaceSnapshot? { value.withLock { $0?.snapshot } }
    static func replace(_ next: Value?) { value.withLock { $0 = next } }
}

@MainActor
final class MacShortcutPublisher {
    static let shared = MacShortcutPublisher()
    static let isAvailable = ProcessInfo.processInfo.environment["VEYRANDI_MAC_TEST_BOOK"] == nil
    private var windows = Set<UUID>()
    func close(_ id: UUID) {
        windows.remove(id)
        if windows.isEmpty { publish(nil, read: nil) }
    }

    private var source: MacWidgetPublisher.Source?
    private var task: Task<Void, Never>?

    func update(_ next: MacWidgetPublisher.Source?, read: FinancialEngineRead?, window: UUID) {
        windows.insert(window)
        publish(next, read: read)
    }

    private func publish(_ next: MacWidgetPublisher.Source?, read: FinancialEngineRead?) {
        guard next != source else { return }
        task?.cancel()
        NativeAutomationCatalogStore.replace(nil)
        source = next
        guard Self.isAvailable, let next, !next.masked, let read, next.basis == read.basis else { return }
        task = Task {
            do {
                let result = try await Self.build(next, read: read)
                try Task.checkCancellation()
                guard source == next else { return }
                NativeAutomationCatalogStore.replace(result)
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled else { return }
                source = nil
                NativeFailureLog.record("Mac shortcut catalog", error)
            }
        }
    }

    @concurrent private static func build(_ source: MacWidgetPublisher.Source, read: FinancialEngineRead)
        async throws -> NativeAutomationCatalogStore.Value
    {
        let snapshot = try await MacWidgetPublisher.snapshot(source, read: read)
        try Task.checkCancellation()
        let catalog = NativeAutomationCatalog.make(
            book: read.ledger, spaceName: source.name, today: source.today,
            upcoming: snapshot.spaces.first?.upcoming.items ?? [], amountsHidden: false)
        return .init(catalog: catalog, snapshot: snapshot)
    }
}

struct MacShortcutReview: ViewModifier {
    let ledger: MacLedger
    let available: Bool
    let begin: (NativeEntryDraft) -> Void
    @AppStorage(VeyrandiMacApp.setting("macShortcuts")) private var enabled = false
    @Environment(\.locale) private var locale
    @Environment(\.controlActiveState) private var windowState
    @State private var failed = false

    private var ready: Bool {
        enabled && available && windowState == .key && ledger.canSave && MacShortcutPublisher.isAvailable
    }

    private var requests: [NativeAutomationEntryRequest] {
        guard ready, let space = ledger.read?.basis.spaceID.rawValue else { return [] }
        return NativeAutomationEntryInbox.shared.pending.filter { $0.spaceID == space }
    }

    func body(content: Content) -> some View {
        content
            .onChange(of: requests, initial: true) { _, values in
                if !values.isEmpty { receive() }
            }
            .alert("Could not open a draft from Shortcuts.", isPresented: $failed) {
                Button("Retry") { receive() }
                Button("Cancel", role: .cancel) {}
            }
    }

    private func receive() {
        guard ready, let session = ledger.session, let book = session.book,
            let store = session.draftStore as? any NativeEntryDraftImporting
        else { return }
        let inbox = NativeAutomationEntryInbox.shared
        let pending = inbox.take(spaceID: book.spaceID.rawValue)
        guard !pending.isEmpty else { return }
        Task {
            var completed: [NativeAutomationEntryRequest] = []
            var last: UUID?
            defer { inbox.finish(pending, consumed: completed) }
            for request in pending {
                guard ready, ledger.session === session, let current = session.book else { break }
                do {
                    last = try await request.importDraft(in: current, locale: locale, store: store) ?? last
                    completed.append(request)
                } catch is NativeAutomationEntryFailure {
                    completed.append(request)
                    failed = true
                } catch {
                    failed = true
                    break
                }
            }
            guard let last, ledger.session === session else { return }
            await ledger.entries.refresh()
            if ready, ledger.session === session, let draft = ledger.entries.retained.first(where: { $0.id == last }) {
                begin(draft)
            }
        }
    }
}
