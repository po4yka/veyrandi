#if os(iOS)
    import Foundation
    public import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    private struct NativeLocalBooksKey: EnvironmentKey {
        static let defaultValue: NativeLocalBooksSession? = nil
    }

    extension EnvironmentValues {
        var nativeLocalBooksSession: NativeLocalBooksSession? {
            get { self[NativeLocalBooksKey.self] }
            set { self[NativeLocalBooksKey.self] = newValue }
        }
    }

    public extension View {
        func nativeLocalBooks(_ session: NativeLocalBooksSession?) -> some View {
            environment(\.nativeLocalBooksSession, session)
        }
    }

    public struct NativeEmptyLocalBooks: View {
        private let session: NativeLocalBooksSession
        public init(session: NativeLocalBooksSession) { self.session = session }
        public var body: some View { NavigationStack { NativeLocalBooks(session: session) } }
    }

    struct NativeBookDestination: View {
        enum Context { case entry, name, file }
        let spaceID: SpaceID
        let context: Context
        @Environment(\.nativeLocalBooksSession) private var localBooks
        @Environment(\.nativeDataExportSession) private var export
        @Environment(\.nativeRootNotice) private var example
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        private var name: String {
            let text = Localizer(locale: locale)
            if !hidden, example != nil { return text("Example book") }
            let books = localBooks?.value?.books ?? export?.books ?? []
            guard let book = books.first(where: { $0.spaceID == spaceID }) else {
                return text("Current book")
            }
            if !hidden, case .current = book.location { return text("Personal") }
            let labels = NativeLocalBookLabels(validating: books)
            return labels?.listedLabel(for: book, hidden: hidden, locale: locale) ?? text("Unavailable")
        }

        var body: some View {
            switch context {
            case .name: Text(verbatim: name)
            case .entry: Text.shell("Saves to \(name)")
            case .file:
                Text.shell("Import into \(name)")
                    .foregroundStyle(Lumen.secondaryInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    struct NativeLocalBooks: View {
        let session: NativeLocalBooksSession
        @Environment(\.nativeDeletionSession) private var deletion
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @State private var name = ""

        private var nameBinding: Binding<String> {
            .init(get: { hidden ? "" : name }, set: { if !hidden { name = $0 } })
        }

        private var creation: some View {
            Section {
                Text.shell("Create a local space to start recording.")
                TextField(text: nameBinding) { Text.shell("Name").foregroundStyle(Lumen.secondaryInk) }
                    .disabled(session.isBusy || session.creationReview != nil || hidden)
                    .accessibilityIdentifier("native.localBooks.name")
                if let review = session.creationReview {
                    LabeledContent {
                        Text(verbatim: hidden ? Localizer(locale: locale)("Local space") : review.book.name)
                            .foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Name")
                    }
                    Button {
                        Task { _ = await session.acceptCreation() }
                    } label: {
                        Text.shell(session.failed ? "Retry original save" : "Create local space")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(session.isBusy).accessibilityIdentifier("native.localBooks.create.confirm")
                } else {
                    Button {
                        Task { await session.prepareCreation(name: name) }
                    } label: {
                        Text.shell("Review changes")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(session.isBusy || name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityIdentifier("native.localBooks.create.review")
                }
            } header: {
                Text.shell("No local spaces")
            }
        }

        private func selection(_ review: NativeReviewedLocalBookSelection) -> some View {
            Section {
                if let target = review.registry.books.first(where: { $0.spaceID == review.target.spaceID }) {
                    let labels = NativeLocalBookLabels(validating: review.registry.books)
                    LabeledContent {
                        Text(
                            verbatim: labels?.listedLabel(for: target, hidden: hidden, locale: locale)
                                ?? Localizer(locale: locale)("Unavailable")
                        )
                        .accessibilityIdentifier(
                            "native.localBooks.selection.name.\(target.spaceID.rawValue.uuidString)"
                        ).foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Name")
                    }
                }
                Text.shell("Switching opens the chosen space. Saved records stay in their original space.")
                Button {
                    Task { _ = await session.acceptSelection() }
                } label: {
                    Text.shell("Switch space")
                }
                .buttonStyle(.actionCapsule)
                .disabled(session.isBusy).accessibilityIdentifier("native.localBooks.confirm")
                Button {
                    session.pauseReview()
                } label: {
                    Text.shell("Cancel")
                }
                .buttonStyle(.actionCapsule)
                .disabled(session.isBusy)
            } header: {
                Text.shell("Review changes")
            }
        }

        var body: some View {
            LumenList {
                if let transfers = session.transfers, let device = session.transferDevice, !hidden,
                    (session.value?.books.count ?? 0) > 1
                {
                    NavigationLink {
                        NativeBookTransferForm(transfers: transfers, device: device, now: session.now) {
                            await session.refreshAfterTransfer()
                        }
                    } label: {
                        Text.shell("Transfer between books")
                    }
                    .accessibilityIdentifier("native.books.transfer")
                }
                NativeDataRestoreLink()
                NativeDataDeletionPendingCopies()
                if let value = session.value {
                    let labels = NativeLocalBookLabels(validating: value.books)
                    ForEach(value.books, id: \.spaceID) { book in
                        Button {
                            Task { await session.prepare(spaceID: book.spaceID) }
                        } label: {
                            HStack {
                                Text(
                                    verbatim: labels?.listedLabel(for: book, hidden: hidden, locale: locale)
                                        ?? Localizer(locale: locale)("Unavailable"))
                                Spacer()
                                if value.selectedSpaceID == book.spaceID { Image(systemName: "checkmark") }
                            }
                        }
                        .disabled(session.isBusy || value.selectedSpaceID == book.spaceID)
                        .accessibilityIdentifier("native.localBook.\(book.spaceID.rawValue.uuidString)")
                        .accessibilityAddTraits(value.selectedSpaceID == book.spaceID ? .isSelected : [])
                    }
                }
                if session.value?.books.isEmpty == true { creation }
                if session.failed { Text.shell("Local spaces could not be opened. Your records are kept.") }
                if let review = session.review { selection(review) }
            }
            .navigationTitle(Text.shell("On this device"))
            .task { await session.load() }
            .task { await deletion?.load() }
        }
    }
#endif
