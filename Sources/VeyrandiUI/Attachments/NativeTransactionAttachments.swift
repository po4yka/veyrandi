#if os(iOS)
    import PDFKit
    import PhotosUI
    import SwiftUI
    import UniformTypeIdentifiers
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeTransactionAttachments: View {
        let owner: NativeAttachmentOwner
        let now: @Sendable () -> Date
        var willChange: () -> Void = {}
        let confirmRemoval: (NativeAttachmentRemoval) -> Void
        @Environment(\.nativeSelectedFiles) private var files
        @Environment(\.nativeAttachmentStore) private var store
        @Environment(\.nativeAttachmentsUnavailable) private var unavailable
        @Environment(\.amountsHidden) private var hidden
        @State private var items: [NativeAttachment] = []
        @State private var photo: PhotosPickerItem?
        @State private var importing = false
        @State private var failure: NativeAttachmentFailure?
        @State private var busy = false
        @State private var work: Task<Void, Never>?
        @State private var runs = 0

        var body: some View {
            if let store {
                section(store).task(id: owner) { await reload(store) }
            } else if unavailable {
                Section {
                    Text.shell("Attachments could not be opened on this device. The record is not affected.")
                        .accessibilityIdentifier("native.attachments.unavailable")
                } header: {
                    Text.shell("Attachments").foregroundStyle(Lumen.secondaryInk)
                }
            }
        }

        private func section(_ store: any NativeAttachmentStore) -> some View {
            Section {
                list(store)
                addButtons
            } header: {
                Text.shell("Attachments").foregroundStyle(Lumen.secondaryInk)
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    Text.shell(owner.storageNote)
                    if let failure { Text.shell(Self.message(failure)) }
                }
                .foregroundStyle(Lumen.secondaryInk)
            }
            .onChange(of: photo) { _, item in add(item, to: store) }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.pdf, .image]) { result in
                if case .success(let url) = result { add(url, to: store) }
            }
        }

        @ViewBuilder private func list(_ store: any NativeAttachmentStore) -> some View {
            if hidden, !items.isEmpty {
                Text.shell("Attachments are hidden while amounts are hidden.").foregroundStyle(Lumen.secondaryInk)
            } else {
                ForEach(items) { item in
                    NativeAttachmentEntry(store: store, item: item) {
                        confirmRemoval(.init { remove(item, from: store) })
                    }
                }
            }
        }

        @ViewBuilder private var addButtons: some View {
            let bundle = Bundle.veyrandiUI
            PhotosPicker(selection: $photo, matching: .images) {
                Label {
                    Text("Add photo", bundle: bundle)
                } icon: {
                    Image(systemName: "photo.badge.plus")
                }
            }
            .disabled(busy)
            .accessibilityIdentifier("native.attachment.addPhoto").nativeWriteControl()
            Button {
                importing = true
            } label: {
                Label {
                    Text.shell("Add document")
                } icon: {
                    Image(systemName: "doc.badge.plus")
                }
            }
            .disabled(busy)
            .accessibilityIdentifier("native.attachment.addDocument").nativeWriteControl()
        }

        private func reload(_ store: any NativeAttachmentStore) async {
            do { items = try await store.attachments(for: owner) } catch {
                items = []
                failure = .storeUnavailable
            }
        }

        private func add(_ item: PhotosPickerItem?, to store: any NativeAttachmentStore) {
            guard let item else { return }
            photo = nil
            run(store) {
                guard let data = try await item.loadTransferable(type: Data.self),
                    let content = await NativeAttachmentImage.photo(data)
                else { throw NativeAttachmentFailure.unsupported }
                _ = try await store.add(
                    content, contentType: NativeAttachmentContent.jpeg, to: owner, at: now())
            }
        }

        private func add(_ url: URL, to store: any NativeAttachmentStore) {
            run(store) {
                guard let files else { throw NativeAttachmentFailure.storeUnavailable }
                let (content, type) = try await NativeAttachmentImage.file(url, using: files)
                _ = try await store.add(content, contentType: type, to: owner, at: now())
            }
        }

        private func remove(_ item: NativeAttachment, from store: any NativeAttachmentStore) {
            run(store) { try await store.remove(item.id) }
        }

        private func run(_ store: any NativeAttachmentStore, _ work: @escaping () async throws -> Void) {
            willChange()
            let prior = self.work
            runs += 1
            let run = runs
            busy = true; failure = nil
            self.work = Task {
                await prior?.value
                defer { if runs == run { busy = false; self.work = nil } }
                do {
                    try await work()
                } catch is CancellationError {
                    return
                } catch {
                    failure = error as? NativeAttachmentFailure ?? .unsupported
                }
                guard !Task.isCancelled else { return }
                await reload(store)
            }
        }

        static func message(_ failure: NativeAttachmentFailure) -> LocalizedStringKey {
            switch failure {
            case .tooLarge: "The file is larger than 10 MB."
            case .unsupported: "Use a photo or a PDF document."
            case .damaged: "This attachment could not be read."
            case .storeUnavailable: "Attachments could not be saved. Try again."
            }
        }
    }

    extension NativeAttachmentOwner {
        fileprivate var storageNote: LocalizedStringKey {
            if case .ownedItem = self {
                return "Photos and PDF documents up to 10 MB stay on this device with the item."
            }
            return "Photos and PDF documents up to 10 MB stay on this device with the record."
        }
    }

    struct NativeAttachmentRemoval {
        let remove: () -> Void
    }

    extension View {
        func nativeAttachmentRemovalQuestion(
            _ removal: Binding<NativeAttachmentRemoval?>,
            note: LocalizedStringKey = "The record and its amount do not change."
        ) -> some View {
            confirmationDialog(
                Text.shell("Remove this attachment?"),
                isPresented: Binding(
                    get: { removal.wrappedValue != nil }, set: { if !$0 { removal.wrappedValue = nil } }),
                titleVisibility: .visible, presenting: removal.wrappedValue
            ) { removal in
                Button(role: .destructive, action: removal.remove) {
                    Text.shell("Remove attachment")
                }
                .buttonStyle(.actionCapsule)
            } message: { _ in
                Text.shell(note)
            }
        }
    }

    private struct NativeAttachmentEntry: View {
        let store: any NativeAttachmentStore
        let item: NativeAttachment
        let confirmRemoval: () -> Void
        @State private var opened = false
        @Environment(\.nativeBookWritable) private var writable

        var body: some View {
            Button {
                opened = true
            } label: {
                NativeAttachmentRow(store: store, item: item)
            }
            .swipeActions {
                if writable {
                    Button(role: .destructive, action: confirmRemoval) {
                        Text.shell("Remove")
                    }
                    .tint(ShellTint.destructive)
                }
            }
            .accessibilityIdentifier("native.attachment.row")
            .sheet(isPresented: $opened) { NativeAttachmentViewer(store: store, item: item) }
        }
    }

    struct NativeAttachmentRow: View {
        let store: any NativeAttachmentStore
        let item: NativeAttachment
        @State private var preview: UIImage?

        var body: some View {
            HStack(spacing: 12) {
                Group {
                    if let preview {
                        Image(uiImage: preview).resizable().scaledToFill()
                    } else {
                        Image(systemName: item.isImage ? "photo" : "doc.richtext").foregroundStyle(Lumen.secondaryInk)
                    }
                }
                .frame(width: 44, height: 44).clipShape(RoundedRectangle(cornerRadius: 6))
                .accessibilityHidden(true)
                VStack(alignment: .leading) {
                    Text.shell(item.isImage ? "Photo" : "PDF document").foregroundStyle(Color.primary)
                    Text(
                        verbatim: ByteCountFormatter.string(
                            fromByteCount: Int64(item.attachment.descriptor.byteCount), countStyle: .file)
                    )
                    .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                }
            }
            .task(id: item.id) {
                guard item.isImage else { return }
                do {
                    let data = try await store.content(of: item.id)
                    guard let image = await NativeAttachmentImage.thumbnail(data, pixels: 132) else { return }
                    preview = UIImage(cgImage: image)
                } catch {
                    preview = nil
                }
            }
        }
    }

    struct NativeAttachmentViewer: View {
        let store: any NativeAttachmentStore
        let item: NativeAttachment
        @Environment(\.dismiss) private var dismiss
        @State private var image: UIImage?
        @State private var document: PDFDocument?
        @State private var damaged = false

        var body: some View {
            NavigationStack {
                Group {
                    if let image {
                        Image(uiImage: image).resizable().scaledToFit()
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .accessibilityLabel(Text.shell("Attached photo"))
                    } else if let document {
                        NativePDFView(document: document)
                    } else if damaged {
                        Text.shell("This attachment could not be read.")
                    } else {
                        LumenSpinner().lumenHold()
                    }
                }
                .lumenSheetTitle(item.isImage ? "Photo" : "PDF document")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) { dismiss() }
                    }
                }
            }
            .task(id: item.id) { await load() }
        }

        @concurrent
        private static func pdf(_ data: Data) async -> sending PDFDocument? {
            PDFDocument(data: data)
        }

        private func load() async {
            image = nil
            document = nil
            damaged = false
            do {
                let data = try await store.content(of: item.id)
                try Task.checkCancellation()
                if item.isImage {
                    let thumbnail = await NativeAttachmentImage.thumbnail(
                        data, pixels: NativeAttachmentImage.maximumPixels)
                    guard !Task.isCancelled else { return }
                    image = thumbnail.map { UIImage(cgImage: $0) }
                } else {
                    let loaded = await Self.pdf(data)
                    guard !Task.isCancelled else { return }
                    document = loaded
                }
                damaged = image == nil && document == nil
            } catch {
                if !Task.isCancelled { damaged = true }
            }
        }
    }

    struct NativePDFView: UIViewRepresentable {
        let document: PDFDocument
        func makeUIView(context: UIViewRepresentableContext<Self>) -> PDFView {
            let view = PDFView()
            view.autoScales = true
            view.document = document
            return view
        }
        func updateUIView(_ view: PDFView, context: UIViewRepresentableContext<Self>) {}
    }
#endif
