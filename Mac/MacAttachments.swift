import AppKit
import PDFKit
import SwiftUI
import UniformTypeIdentifiers
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiPresentation

struct MacAttachments: View {
    let ledger: MacLedger
    let event: LedgerEvent
    @Environment(\.amountsHidden) private var hidden
    @State private var items: [NativeAttachment] = []
    @State private var loading = false
    @State private var importing = false
    @State private var pending: NativeAttachment?
    @State private var preview: NativeAttachment?
    @State private var failure: NativeAttachmentFailure?
    @State private var request = UUID()

    private var visible: Bool {
        !hidden && !ledger.bookReadFailed && ledger.read?.basis.spaceID == event.metadata.spaceID
            && ledger.read?.ledger.events.contains(event) == true
    }

    var body: some View {
        if visible {
            VStack(alignment: .leading, spacing: 12) {
                Text("Attachments").font(Font.allo(.body, weight: .medium)).accessibilityAddTraits(.isHeader)
                if let store = ledger.attachments {
                    content(store)
                } else {
                    Text("Attachments could not be opened on this device. The record is not affected.")
                }
            }
        }
    }

    private var rows: some View {
        ForEach(items) { item in
            HStack {
                Button {
                    preview = item
                } label: {
                    Label {
                        Text(
                            item.attachment.metadata.createdAt,
                            format: .dateTime.day().month().year().hour().minute())
                    } icon: {
                        Image(systemName: item.isImage ? "photo" : "doc.richtext")
                    }
                }.buttonStyle(.link)
                Spacer()
                Button("Remove attachment", systemImage: "trash", role: .destructive) { pending = item }
                    .labelStyle(.iconOnly).buttonStyle(.borderless).disabled(!ledger.canSave)
            }
        }
    }

    private func content(_ store: SwiftDataAttachmentStore) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            rows
            if let failure { Text(message(failure)) }
            Button("Add document", systemImage: "paperclip") { importing = true }
                .disabled(!ledger.canSave).accessibilityIdentifier("addAttachment")
            Text("Photo or PDF up to 10 MB").foregroundStyle(.secondary).font(Font.allo(.footnote))
        }
        .disabled(loading)
        .task(id: ledger.attachmentRevision) { await reload(store) }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.image, .pdf]) { result in
            switch result {
            case .success(let url): add(url, store: store)
            case .failure(let error):
                if (error as? CocoaError)?.code != .userCancelled { failure = .unsupported }
            }
        }
        .confirmationDialog(
            "Remove attachment?",
            isPresented: Binding(
                get: { pending != nil }, set: { if !$0 { pending = nil } }), presenting: pending
        ) { item in
            Button("Remove", role: .destructive) { change(store) { try await store.remove(item.id) } }
            Button("Cancel", role: .cancel) {}
        }
        .sheet(item: $preview) { item in
            MacAttachmentPreview(store: store, item: item)
        }
    }

    private func add(_ url: URL, store: SwiftDataAttachmentStore) {
        change(store) {
            let (body, type) = try await NativeAttachmentImage.file(url, using: NativeSelectedFiles())
            guard visible, ledger.attachments === store else { throw CancellationError() }
            if type == NativeAttachmentContent.pdf {
                guard let document = PDFDocument(data: body), !document.isLocked, document.pageCount > 0
                else { throw NativeAttachmentFailure.unsupported }
            }
            _ = try await store.add(body, contentType: type, to: .event(event.id), at: Date())
        }
    }

    private func change(_ store: SwiftDataAttachmentStore, work: @escaping @MainActor () async throws -> Void) {
        guard visible, !loading, ledger.attachments === store, ledger.canSave else { return }
        loading = true
        failure = nil
        Task {
            defer { loading = false }
            guard visible, ledger.attachments === store, ledger.canSave else { return }
            do {
                try await ledger.changeRecords {
                    try await work(); return true
                }
                ledger.attachmentRevision = UUID()
            } catch is CancellationError {
                return
            } catch { failure = error as? NativeAttachmentFailure ?? .storeUnavailable }
        }
    }

    private func reload(_ store: SwiftDataAttachmentStore) async {
        let token = UUID()
        request = token
        do {
            let result = try await store.attachments(for: .event(event.id))
            guard request == token, visible, ledger.attachments === store, !Task.isCancelled else { return }
            items = result
            failure = nil
        } catch {
            guard request == token, !Task.isCancelled else { return }
            items = []
            failure = error as? NativeAttachmentFailure ?? .storeUnavailable
        }
    }

    private func message(_ error: NativeAttachmentFailure) -> LocalizedStringKey {
        switch error {
        case .tooLarge: "The file is larger than 10 MB."
        case .damaged: "This attachment could not be read."
        case .unsupported: "Use a photo or an unlocked PDF document."
        case .storeUnavailable: "Attachments could not be saved. Try again."
        }
    }
}

private struct MacAttachmentPreview: View {
    let store: SwiftDataAttachmentStore
    let item: NativeAttachment
    @Environment(\.dismiss) private var dismiss
    @Environment(\.amountsHidden) private var hidden
    @AppStorage(VeyrandiMacApp.setting("macBookHidden")) private var locked = false
    @State private var photo: CGImage?
    @State private var document: PDFDocument?
    @State private var failed = false

    var body: some View {
        VStack {
            Group {
                if hidden || locked {
                    Text("Amounts hidden")
                } else if failed {
                    Text("This attachment could not be read.")
                } else if let photo {
                    Image(decorative: photo, scale: 1).resizable().scaledToFit()
                        .accessibilityLabel("Photo")
                } else if let document {
                    MacDocumentPreview(document: document)
                } else {
                    ProgressView()
                }
            }.frame(maxWidth: .infinity, maxHeight: .infinity)
            Button("Done") { dismiss() }.keyboardShortcut(.cancelAction)
        }
        .frame(minWidth: 420, idealWidth: 640, minHeight: 360, idealHeight: 540).padding()
        .task(id: item.id) {
            guard !hidden else { return }
            do {
                let data = try await store.content(of: item.id)
                try Task.checkCancellation()
                if item.isImage {
                    photo = await NativeAttachmentImage.thumbnail(data, pixels: NativeAttachmentImage.maximumPixels)
                } else if let pdf = PDFDocument(data: data), !pdf.isLocked, pdf.pageCount > 0 {
                    document = pdf
                }
                failed = photo == nil && document == nil
            } catch { failed = true }
        }
    }
}

private struct MacDocumentPreview: NSViewRepresentable {
    let document: PDFDocument
    func makeNSView(context: NSViewRepresentableContext<Self>) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.document = document
        return view
    }

    func updateNSView(_ view: PDFView, context: NSViewRepresentableContext<Self>) {
        if view.document !== document { view.document = document }
    }
}
