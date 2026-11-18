#if os(iOS)
    public import Foundation
    public import SwiftUI
    import VeyrandiApplication

    /// The changes of one app version, as a list. After an update the list also holds the changes of each version
    /// that the update skipped.
    struct NativeWhatsNewList: View {
        let version: String
        /// The last version whose notes the person saw, or nil for the notes of `version` only.
        var lastSeen: String?

        var body: some View {
            List {
                let notes = NativeReleaseNotes.notes(after: lastSeen, through: version)
                if notes.isEmpty {
                    Text.shell("This version has no changes to list.")
                }
                ForEach(notes, id: \.titleKey) { note in
                    HStack(alignment: .top, spacing: 14) {
                        Image(systemName: note.symbol).font(.title3).frame(width: 32).accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text.shell(LocalizedStringKey(note.titleKey)).font(.headline)
                            Text.shell(LocalizedStringKey(note.detailKey)).font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .accessibilityIdentifier("native.whatsNew.list")
            .navigationTitle(Text("What's new in \(version)", bundle: VeyrandiTypography.localizationBundle))
            .toolbarTitleDisplayMode(.inline)
        }
    }

    /// The What's new sheet with a version title and a Done button.
    struct NativeWhatsNewSheet: View {
        let version: String
        var lastSeen: String?
        let done: () -> Void

        var body: some View {
            NavigationStack {
                NativeWhatsNewList(version: version, lastSeen: lastSeen)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button(action: done) { Text.shell("Done") }
                                .accessibilityIdentifier("native.whatsNew.done")
                        }
                    }
            }
            .interactiveDismissDisabled()
        }
    }

    extension View {
        /// Shows What's new once after an update with visible changes. It never shows at first launch, over the
        /// Add sheet or another sheet, or over the app lock. A deferred sheet shows when the obstacle clears.
        public func nativeWhatsNew(shell: ShellState, lock: AppLockSession, namespace: UUID?) -> some View {
            modifier(NativeWhatsNewModifier(shell: shell, lock: lock, namespace: namespace))
        }
    }

    private struct NativeWhatsNewModifier: ViewModifier {
        let shell: ShellState
        let lock: AppLockSession
        let namespace: UUID?
        @State private var version: String?

        private var store: NativeWhatsNewStore { NativeWhatsNewStore(namespace: namespace) }

        func body(content: Content) -> some View {
            content
                .sheet(isPresented: .init(get: { version != nil }, set: { if !$0 { finish() } })) {
                    if let version {
                        NativeWhatsNewSheet(version: version, lastSeen: store.lastSeenVersion, done: finish)
                    }
                }
                .task { evaluate() }
                .onChange(of: shell.sheet) { _, _ in evaluate() }
                .onChange(of: lock.shouldCover) { _, _ in evaluate() }
        }

        private func evaluate() {
            guard version == nil, let current = NativeReleaseNotes.currentVersion else { return }
            let decision = NativeWhatsNewPolicy.decide(
                currentVersion: current, lastSeenVersion: store.lastSeenVersion,
                hasNotes: !NativeReleaseNotes.notes(after: store.lastSeenVersion, through: current).isEmpty,
                entryOrSheetOpen: shell.sheet != nil,
                locked: lock.shouldCover || lock.isLocked)
            switch decision {
            case .recordSilently: store.record(current)
            case .show: version = current
            case .none, .deferred: break
            }
        }

        private func finish() {
            if let version { store.record(version) }
            version = nil
        }
    }
#endif
