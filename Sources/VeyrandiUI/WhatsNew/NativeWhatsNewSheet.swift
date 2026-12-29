#if os(iOS)
    public import Foundation
    public import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    struct NativeWhatsNewList: View {
        let version: String
        var lastSeen: String?

        var body: some View {
            LumenList {
                let notes = NativeReleaseNotes.notes(after: lastSeen, through: version)
                if notes.isEmpty {
                    Text.shell("This version has no changes to list.")
                }
                ForEach(notes, id: \.titleKey) { note in
                    HStack(alignment: .top, spacing: 14) {
                        if let icon = SettingsIcon(rawValue: note.symbol) {
                            SettingsGlyph(icon: icon).frame(width: 32).accessibilityHidden(true)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text.shell(LocalizedStringKey(note.titleKey)).font(Font.allo(.body, weight: .medium))
                            Text.shell(LocalizedStringKey(note.detailKey)).font(Font.allo(.subheadline))
                                .foregroundStyle(Lumen.secondaryInk)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .accessibilityIdentifier("native.whatsNew.list")
            .navigationTitle(Text("What's new in \(version)", bundle: Bundle.veyrandiUI))
            .toolbarTitleDisplayMode(.inline)
        }
    }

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
        public func nativeWhatsNew(
            shell: ShellState, lock: AppLockSession, isOpen: Bool, namespace: UUID?
        ) -> some View {
            modifier(NativeWhatsNewModifier(shell: shell, lock: lock, isOpen: isOpen, namespace: namespace))
        }
    }

    private struct NativeWhatsNewModifier: ViewModifier {
        let shell: ShellState
        let lock: AppLockSession
        let isOpen: Bool
        let namespace: UUID?
        @State private var version: String?
        @Environment(\.nativeDevicePreferences) private var preferences

        private var store: NativeWhatsNewStore { NativeWhatsNewStore(store: preferences.store, namespace: namespace) }

        func body(content: Content) -> some View {
            content
                .sheet(isPresented: .init(get: { version != nil }, set: { if !$0 { finish() } })) {
                    if let version {
                        NativeWhatsNewSheet(version: version, lastSeen: store.lastSeenVersion, done: finish)
                    }
                }
                .onChange(of: isOpen, initial: true) { _, _ in evaluate() }
                .onChange(of: shell.sheet) { _, _ in evaluate() }
                .onChange(of: lock.shouldCover) { _, _ in evaluate() }
        }

        private func evaluate() {
            guard isOpen, version == nil, let current = NativeReleaseNotes.currentVersion else { return }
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
