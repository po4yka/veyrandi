#if os(iOS)
    public import Foundation
    public import Observation
    public import SwiftUI
    import UniformTypeIdentifiers
    public import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeMembersLink: View {
        @Environment(\.nativeSharingSession) private var session

        var body: some View {
            if let session {
                NavigationLink {
                    NativeMembersSettings(session: session).settingsSheetClose()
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
                    if value == .background { _ = inbox.take() }
                }
                .sheet(item: $received) { link in
                    if let session { NativeJoinSheet(session: session, initial: link.text) }
                }
        }

        private struct Trigger: Equatable {
            let session: ObjectIdentifier?
            let syncedAt: Date?
            let syncFailure: NativeSyncError?
        }

        private struct InboxTrigger: Hashable {
            let pending: String?
            let session: ObjectIdentifier?
        }
    }

    struct NativeRootAccessBanner: View {
        @Environment(\.nativeSharingSession) private var session
        @Environment(\.nativeSyncSession) private var sync
        @Environment(\.nativeRecordUndoBannerHeight) private var undoHeight
        @State private var height: CGFloat = 0

        var body: some View {
            LumenFloatingGroup {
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
                .onGeometryChange(for: CGFloat.self, of: \.size.height) { height = $0 }
            }
            .padding(.bottom, height > 0 ? undoHeight : 0)
        }
    }

    struct NativeRecordAuthorRow: View {
        let event: EntityID<LedgerEvent>
        @Environment(\.nativeSharingSession) private var sharing
        @Environment(\.nativeSyncSession) private var sync
        @Environment(NativeLedgerSession.self) private var ledger

        var body: some View {
            if let member = author {
                LabeledContent {
                    Group {
                        if let name = member.name, !name.isEmpty {
                            Text(verbatim: name)
                        } else {
                            Text.shell(NativeSharingText.role(member.role))
                        }
                    }
                    .foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Added by")
                }
                .accessibilityIdentifier("native.transaction.author")
            }
        }

        private var author: NativeShareParticipant? {
            guard let sharing, let participant = NativeRecordAuthor.participant(of: event, sync: sync, ledger: ledger),
                let member = sharing.overview.members.first(where: { $0.id == participant }), !member.isCurrentUser
            else { return nil }
            return member
        }
    }

    extension NativeRecordAuthor {
        @MainActor
        static func participant(
            of event: EntityID<LedgerEvent>, sync: NativeSyncSession?, ledger: NativeLedgerSession
        ) -> String? {
            guard let sync, let book = ledger.book, let device = deviceID(of: event, in: book) else { return nil }
            return sync.status.authors[device]
        }
    }

    struct NativeRecordAuthorLoad: ViewModifier {
        let event: EntityID<LedgerEvent>
        @Environment(\.nativeSharingSession) private var sharing
        @Environment(\.nativeSyncSession) private var sync
        @Environment(NativeLedgerSession.self) private var ledger

        func body(content: Content) -> some View {
            let participant = NativeRecordAuthor.participant(of: event, sync: sync, ledger: ledger)
            content.task(id: participant) {
                guard let participant, let sharing, let status = sync?.status, participant != status.ownParticipant,
                    !sharing.overview.members.contains(where: { $0.id == participant })
                else { return }
                await sharing.load()
            }
        }
    }

    struct NativeSyncRootBanner: View {
        let session: NativeSyncSession
        @State private var details = false
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            if let banner = NativeSyncBanner(status: session.status, failure: session.failure) {
                let layout =
                    textSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                    : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
                layout {
                    if !textSize.isAccessibilitySize {
                        Image(systemName: symbol(banner)).foregroundStyle(Lumen.secondaryInk)
                    }
                    message(banner).frame(maxWidth: .infinity, alignment: .leading)
                    Button {
                        details = true
                    } label: {
                        Text.shell("Details")
                    }
                    .accessibilityIdentifier("native.syncBanner.details")
                }
                .font(Font.allo(.subheadline))
                .padding(.horizontal, 16).padding(.vertical, 12)
                .lumenFloating(.block)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.syncBanner")
                .padding(.horizontal, 16).padding(.bottom, 8)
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
            case .offline, .signedOut, .stopped, .keyReplaced, .keyMissing, .cloudKeyUnavailable, .copyRemoved,
                .cannotSync:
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
            case .stopped: Text.shell("Sync stopped on this device")
            case .keyReplaced, .keyMissing: Text.shell("Sync stopped. Join this book again")
            case .cloudKeyUnavailable: Text.shell("The iCloud recovery key is unavailable")
            case .copyRemoved: Text.shell("iCloud has no copy of this book")
            case .cannotSync: Text.shell("This book cannot sync")
            }
        }
    }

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
                                .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                                .accessibilityIdentifier("native.access.waiting")
                        }
                    }
                    Spacer(minLength: 0)
                    if access.change != nil {
                        Button(action: acknowledge) { Text.shell("OK") }
                            .accessibilityIdentifier("native.access.acknowledge")
                    }
                }
                .font(Font.allo(.subheadline))
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .lumenFloating(.block)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.access.banner")
                .padding(.horizontal, 16).padding(.bottom, 8)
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
