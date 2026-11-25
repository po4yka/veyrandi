#if os(iOS)
    import PDFKit
    import PhotosUI
    import SwiftUI
    import UniformTypeIdentifiers
    import VeyrandiApplication
    import VeyrandiCore

    /// The photos and documents of one record. Adding or removing one never changes the record itself.
    struct NativeTransactionAttachments: View {
        let event: EntityID<LedgerEvent>
        /// Asks before a removal. The page hosts the question, because a dialog on a row does not appear after a swipe.
        let confirmRemoval: (NativeAttachmentRemoval) -> Void
        @Environment(\.nativeAttachmentStore) private var store
        @Environment(\.nativeAttachmentsUnavailable) private var unavailable
        @Environment(\.amountsHidden) private var hidden
        @State private var items: [NativeAttachment] = []
        @State private var photo: PhotosPickerItem?
        @State private var importing = false
        @State private var failure: NativeAttachmentFailure?
        @State private var busy = false
        /// The running add or remove. It finishes even when its row scrolls away or the page closes, because the
        /// person chose to add or remove the file; the handle keeps a second run from starting.
        @State private var work: Task<Void, Never>?
        @State private var runs = 0

        var body: some View {
            if let store {
                section(store).task(id: event) { await reload(store) }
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
                    Text.shell("Photos and PDF documents up to 10 MB stay on this device with the record.")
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
                // A receipt shows amounts, so hidden mode hides the attachments too.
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
            // The picker label closure is not main-actor isolated, so it reads a captured bundle.
            let bundle = VeyrandiTypography.localizationBundle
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
            do { items = try await store.attachments(for: .event(event)) } catch {
                // The rows of an earlier record must not stay under this one.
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
                    content, contentType: NativeAttachmentContent.jpeg, to: .event(event), at: Date())
            }
        }

        private func add(_ url: URL, to store: any NativeAttachmentStore) {
            run(store) {
                let (content, type) = try await NativeAttachmentImage.file(url)
                _ = try await store.add(content, contentType: type, to: .event(event), at: Date())
            }
        }

        private func remove(_ item: NativeAttachment, from store: any NativeAttachmentStore) {
            run(store) { try await store.remove(item.id) }
        }

        private func run(_ store: any NativeAttachmentStore, _ work: @escaping () async throws -> Void) {
            // A confirmed removal during a slow add is not dropped: it runs after the work in progress.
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

    /// A removal that waits for the answer to the question of the page.
    struct NativeAttachmentRemoval {
        let remove: () -> Void
    }

    extension View {
        func nativeAttachmentRemovalQuestion(_ removal: Binding<NativeAttachmentRemoval?>) -> some View {
            confirmationDialog(
                Text.shell("Remove this attachment?"),
                isPresented: Binding(
                    get: { removal.wrappedValue != nil }, set: { if !$0 { removal.wrappedValue = nil } }),
                titleVisibility: .visible, presenting: removal.wrappedValue
            ) { removal in
                Button(role: .destructive, action: removal.remove) {
                    Text.shell("Remove attachment")
                }
            } message: { _ in
                Text.shell("The record and its amount do not change.")
            }
        }
    }

    /// The row of one attachment with its viewer. The viewer belongs to the row: on a Section a modifier applies to its
    /// header, rows, and footer, and the sheet closes itself. Hidden amounts remove the row and close the viewer.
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
                }
            }
            .accessibilityIdentifier("native.attachment.row")
            .sheet(isPresented: $opened) { NativeAttachmentViewer(store: store, item: item) }
        }
    }

    /// One attachment: a small preview of a photo, or the document symbol.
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
                    .font(.caption).foregroundStyle(Lumen.secondaryInk)
                }
            }
            .task(id: item.id) {
                guard item.isImage, let data = try? await store.content(of: item.id),
                    let image = await NativeAttachmentImage.thumbnail(data, pixels: 132)
                else { return }
                preview = UIImage(cgImage: image)
            }
        }
    }

    /// A full view of one attachment, read on this iPhone.
    struct NativeAttachmentViewer: View {
        let store: any NativeAttachmentStore
        let item: NativeAttachment
        @Environment(\.dismiss) private var dismiss
        @State private var data: Data?
        @State private var damaged = false

        var body: some View {
            NavigationStack {
                Group {
                    if let data, item.isImage, let image = UIImage(data: data) {
                        Image(uiImage: image).resizable().scaledToFit()
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .accessibilityLabel(Text.shell("Attached photo"))
                    } else if let data, let document = PDFDocument(data: data) {
                        NativePDFView(document: document)
                    } else if damaged || data != nil {
                        // Stored content that is neither a photo nor a PDF cannot load later either.
                        Text.shell("This attachment could not be read.")
                    } else {
                        ProgressView()
                    }
                }
                .navigationTitle(Text.shell(item.isImage ? "Photo" : "PDF document"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) { dismiss() }
                    }
                }
            }
            .task {
                do { data = try await store.content(of: item.id) } catch { damaged = true }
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
