#if os(iOS)
    public import Foundation
    public import Observation
    public import SwiftUI
    import UniformTypeIdentifiers
    public import VeyrandiApplication
    import VeyrandiCore

    struct NativeMembersLink: View {
        @Environment(\.nativeSharingSession) private var session

        var body: some View {
            if let session {
                NavigationLink {
                    NativeMembersSettings(session: session)
                } label: {
                    Text.shell("Members and sharing")
                }
                .accessibilityIdentifier("native.settings.members")
            }
        }
    }

    private struct NativeSharingSessionKey: EnvironmentKey {
        static let defaultValue: NativeSharingSession? = nil
    }

    public extension EnvironmentValues {
        var nativeSharingSession: NativeSharingSession? {
            get { self[NativeSharingSessionKey.self] }
            set { self[NativeSharingSessionKey.self] = newValue }
        }
    }

    /// An invitation link that the system opened. It holds a secret, so it stays only in memory.
    @MainActor @Observable
    public final class NativeSharingLinkInbox {
        public static let shared = NativeSharingLinkInbox()
        public private(set) var pending: String?
        private init() {}
        public func receive(_ url: URL) { pending = url.absoluteString }
        public func take() -> String? {
            defer { pending = nil }
            return pending
        }
    }

    public extension View {
        /// Provides the session, shows the access of this person above the app, and opens a received invitation.
        @MainActor
        func nativeSharing(
            _ session: NativeSharingSession?, syncedAt: Date?, syncFailure: NativeSyncError?
        ) -> some View {
            environment(\.nativeSharingSession, session)
                .modifier(NativeSharingPresenter(session: session, syncedAt: syncedAt, syncFailure: syncFailure))
        }
    }

    private struct NativeSharingPresenter: ViewModifier {
        let session: NativeSharingSession?
        let syncedAt: Date?
        /// A removal ends the sync with a failure, and the banner must show it without a later success.
        let syncFailure: NativeSyncError?
        @Environment(\.scenePhase) private var phase
        @State private var received: ReceivedLink?
        private let inbox = NativeSharingLinkInbox.shared

        private struct ReceivedLink: Identifiable {
            let id = UUID()
            let text: String
        }

        func body(content: Content) -> some View {
            content
                .environment(\.nativeBookWritable, session?.access?.canWrite ?? true)
                .task(
                    id: Trigger(
                        session: session.map(ObjectIdentifier.init), syncedAt: syncedAt, syncFailure: syncFailure)
                ) {
                    await session?.reloadAccess()
                }
                .task(id: InboxTrigger(pending: inbox.pending, session: session.map(ObjectIdentifier.init))) {
                    guard session != nil, let text = inbox.take() else { return }
                    received = .init(text: text)
                }
                .onChange(of: phase) { _, value in
                    // A link that nothing opened does not keep its secret while the app is in the background.
                    if value == .background { _ = inbox.take() }
                }
                .sheet(item: $received) { link in
                    if let session { NativeJoinSheet(session: session, initial: link.text) }
                }
        }

        private struct Trigger: Hashable {
            let session: ObjectIdentifier?
            let syncedAt: Date?
            let syncFailure: NativeSyncError?
        }

        private struct InboxTrigger: Hashable {
            let pending: String?
            let session: ObjectIdentifier?
        }
    }

    /// The access banner of a root screen. It sits inside the navigation stack, above the tab bar and below the
    /// toolbar.
    struct NativeRootAccessBanner: View {
        @Environment(\.nativeSharingSession) private var session
        @Environment(\.nativeSyncSession) private var sync

        var body: some View {
            VStack(spacing: 0) {
                if let session, let access = session.access {
                    NativeSpaceAccessBanner(
                        access: access, bookName: session.bookName, waiting: sync?.status.waitingCommands ?? 0
                    ) {
                        Task { await session.acknowledgeChange() }
                    }
                }
                if let sync { NativeSyncRootBanner(session: sync) }
            }
        }
    }

    /// "Added by" on a record of a shared book, when another member added it. A private book shows nothing.
    struct NativeRecordAuthorRow: View {
        let event: EntityID<LedgerEvent>
        @Environment(\.nativeSharingSession) private var sharing
        @Environment(\.nativeSyncSession) private var sync
        @Environment(NativeLedgerSession.self) private var ledger

        var body: some View {
            if let name = author {
                LabeledContent {
                    Text(verbatim: name).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Added by")
                }
                .accessibilityIdentifier("native.transaction.author")
            }
        }

        private var author: String? {
            guard let sharing, let participant = NativeRecordAuthor.participant(of: event, sync: sync, ledger: ledger),
                let member = sharing.overview.members.first(where: { $0.id == participant }), !member.isCurrentUser
            else { return nil }
            return member.name
        }
    }

    extension NativeRecordAuthor {
        /// The iCloud participant that added the record; nil in a private book.
        @MainActor
        static func participant(
            of event: EntityID<LedgerEvent>, sync: NativeSyncSession?, ledger: NativeLedgerSession
        ) -> String? {
            guard let sync, let book = ledger.book, let device = deviceID(of: event, in: book) else { return nil }
            return sync.status.authors[device]
        }
    }

    /// Loads the members of a shared book for `NativeRecordAuthorRow`. It is a modifier of a visible row, so the
    /// section has no empty row for the load and its veil keeps its shape.
    struct NativeRecordAuthorLoad: ViewModifier {
        let event: EntityID<LedgerEvent>
        @Environment(\.nativeSharingSession) private var sharing
        @Environment(\.nativeSyncSession) private var sync
        @Environment(NativeLedgerSession.self) private var ledger

        func body(content: Content) -> some View {
            let participant = NativeRecordAuthor.participant(of: event, sync: sync, ledger: ledger)
            content.task(id: participant) {
                // The members come from iCloud; they load once when a record of a shared book opens.
                if participant != nil, sharing?.overview.members.isEmpty == true { await sharing?.load() }
            }
        }
    }

    /// The one sync state that needs the person, with Details to the Sync and backup page.
    struct NativeSyncRootBanner: View {
        let session: NativeSyncSession
        @State private var details = false

        var body: some View {
            if let banner = NativeSyncBanner(status: session.status, failure: session.failure) {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Image(systemName: symbol(banner)).foregroundStyle(.secondary)
                    message(banner).frame(maxWidth: .infinity, alignment: .leading)
                    Button {
                        details = true
                    } label: {
                        Text.shell("Details")
                    }
                    .accessibilityIdentifier("native.syncBanner.details")
                }
                .font(.subheadline)
                .padding(.horizontal, 16).padding(.vertical, 8)
                // An edge bar keeps the system bar material until pushed pages and sheets move to the surface layers.
                // swiftlint:disable:next native_surface_material
                .background(.bar)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.syncBanner")
                .sheet(isPresented: $details) {
                    NavigationStack {
                        NativeSyncSettings(session: session)
                            .toolbar {
                                ToolbarItem(placement: .confirmationAction) {
                                    Button {
                                        details = false
                                    } label: {
                                        Text.shell("Done")
                                    }
                                }
                            }
                    }
                }
            }
        }

        private func symbol(_ banner: NativeSyncBanner) -> String {
            switch banner {
            case .needsReview: "exclamationmark.icloud"
            case .offline, .signedOut, .removed, .keyReplaced, .keyMissing, .copyRemoved, .cannotSync:
                "icloud.slash"
            case .storageFull: "externaldrive.badge.exclamationmark"
            }
        }

        private func message(_ banner: NativeSyncBanner) -> Text {
            switch banner {
            case .needsReview(let count): Text.shell("Sync: \(count) changes need review")
            case .offline(let waiting): Text.shell("Offline. \(waiting) changes wait on this device")
            case .storageFull(let waiting): Text.shell("iCloud storage is full. \(waiting) changes wait")
            case .signedOut: Text.shell("Sign in to iCloud to sync")
            case .removed: Text.shell("This device was removed from sync")
            case .keyReplaced, .keyMissing: Text.shell("Sync stopped. Join this book again")
            case .copyRemoved: Text.shell("iCloud has no copy of this book")
            case .cannotSync: Text.shell("This book cannot sync")
            }
        }
    }

    /// States the access of this person and what changed. Each root screen shows it, so no screen needs its own copy.
    struct NativeSpaceAccessBanner: View {
        let access: NativeSpaceAccessRecord
        let bookName: String
        let waiting: Int
        let acknowledge: () -> Void

        var body: some View {
            if access.standing != .active || access.role == .viewer || access.change != nil {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        message
                        if waiting > 0, !access.canWrite {
                            Text.shell("Changes not delivered: \(waiting)")
                                .font(.footnote).foregroundStyle(.secondary)
                                .accessibilityIdentifier("native.access.waiting")
                        }
                    }
                    Spacer(minLength: 0)
                    if access.change != nil {
                        Button(action: acknowledge) { Text.shell("OK") }
                            .accessibilityIdentifier("native.access.acknowledge")
                    }
                }
                .font(.subheadline)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                // An edge bar keeps the system bar material until pushed pages and sheets move to the surface layers.
                // swiftlint:disable:next native_surface_material
                .background(.bar)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.access.banner")
            }
        }

        @ViewBuilder private var message: some View {
            switch access.standing {
            case .removed:
                Text.shell("You no longer have access to \(bookName). This copy stays here and stops updating.")
            case .left:
                Text.shell("You left \(bookName). This copy stays here and stops updating.")
            case .active:
                if access.change != nil {
                    Text.shell("Your role is now \(Text.shell(NativeSharingText.role(access.role))).")
                } else {
                    Text.shell("View only. Ask the owner for edit access.")
                }
            }
        }
    }
#endif
