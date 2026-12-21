import SwiftUI
import UniformTypeIdentifiers
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence
import VeyrandiPresentation

struct MacCaptureStart: Identifiable {
    let id = UUID()
    let file: URL?

    static func supports(_ url: URL) -> Bool {
        guard url.isFileURL, let type = UTType(filenameExtension: url.pathExtension) else { return false }
        return type.conforms(to: .image) || type.conforms(to: .pdf) || type == .plainText || type == .utf8PlainText
    }
}

struct MacCapture: View {
    let ledger: MacLedger
    let source: NativeLedgerSession
    let start: MacCaptureStart
    let account: EntityID<AccountUnit>?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @AppStorage(VeyrandiMacApp.setting("macBookHidden")) private var locked = false
    @Environment(\.amountsHidden) private var hidden
    @State private var session: NativeCaptureSession?
    @State private var file: URL?
    @State private var choosing = false
    @State private var loading = false
    @State private var failure: LocalizedStringKey?
    @State private var image: CGImage?
    @State private var data: Data?
    @State private var crop = NativeCaptureCrop.full
    @State private var text = ""
    @State private var working = false
    @State private var discarding = false

    private var safe: Bool { !hidden && !locked && ledger.session === source && !ledger.bookReadFailed }
    private var busy: Bool { loading || working || session?.busy == true }
    private var unsaved: Bool { session?.phase == .review && session?.cards.isEmpty == false }
    private var today: FinancialDate? { MacFinancialDateText.localDay(source.now()) }

    var body: some View {
        VStack(spacing: 12) {
            if safe {
                if let session {
                    switch session.phase {
                    case .review: review(session)
                    case .reading, .analyzing:
                        ProgressView("Reading on this Mac…").frame(maxHeight: .infinity)
                        Button("Stop") { session.cancel() }
                    case .input: input
                    case .saved:
                        Label("Saved", systemImage: "checkmark.circle").frame(maxHeight: .infinity)
                    }
                    if let error = session.failure { Text(Self.message(error)) }
                    if session.imageNotKept { Text("The record was saved without the photo.") }
                } else {
                    input
                }
                if let failure { Text(failure) }
            } else {
                Text("Content hidden").frame(maxHeight: .infinity)
            }
            Divider()
            HStack {
                Button("Done") {
                    if unsaved { discarding = true } else { close() }
                }
                .disabled(working || session?.hasRetainedCommand == true).keyboardShortcut(.cancelAction)
                Spacer()
                if safe, let session, session.phase == .review {
                    Button("Save selected") { save(session) }
                        .buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
                        .disabled(!ledger.canSave || busy || session.selectedReadyCount == 0 || today == nil)
                }
            }
        }
        .padding(20)
        .frame(minWidth: 680, idealWidth: 800, minHeight: 440, idealHeight: 560)
        .interactiveDismissDisabled(working || unsaved || session?.hasRetainedCommand == true)
        .confirmationDialog("Discard the recognized records?", isPresented: $discarding) {
            Button("Discard", role: .destructive) { close() }
            Button("Keep editing", role: .cancel) {}
        }
        .task { if let url = start.file { await openDropped(url) } }
        .onDisappear { session?.cancel() }
        .onChange(of: safe) { if !safe { session?.cancel() } }
    }

    private var input: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button("Choose receipt or document…", systemImage: "doc.badge.plus") { choosing = true }
                if let file {
                    Text(verbatim: file.lastPathComponent).lineLimit(1).truncationMode(.middle)
                    Button("Remove") { reset() }
                }
            }
            if loading {
                ProgressView().frame(maxHeight: .infinity)
            } else if let image {
                MacReceiptCrop(image: image, crop: $crop)
            } else if file == nil {
                Text("Type or paste transactions").font(Font.allo(.body, weight: .medium))
                TextEditor(text: $text).font(Font.allo(.body)).accessibilityIdentifier("captureText")
                    .border(.separator)
                if text.count > NativeCaptureInput.textLimit { Text("Use up to 600 characters.") }
            } else {
                Text("PDF or text, up to 10 MB and 10 pages").frame(maxHeight: .infinity)
            }
            Text("This Mac reads the selected data. You review the results before saving.")
                .foregroundStyle(.secondary)
            Button("Analyze", action: analyze)
                .accessibilityIdentifier("analyzeCapture")
                .disabled(
                    today == nil
                        || (file == nil
                            && (text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                || text.count > NativeCaptureInput.textLimit))
                )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .disabled(busy)
        .fileImporter(isPresented: $choosing, allowedContentTypes: [.image, .pdf, .plainText]) { result in
            if case .success(let url) = result { Task { await open(url) } }
        }
        .dropDestination(for: URL.self, isEnabled: !busy) { urls, _ in
            guard urls.count == 1, let url = urls.first else { return }
            Task { await open(url) }
        }
    }

    private func review(_ session: NativeCaptureSession) -> some View {
        HSplitView {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if let image {
                        Image(decorative: image, scale: 1).resizable().scaledToFit().accessibilityLabel("Receipt")
                    }
                    Text(verbatim: session.text).textSelection(.enabled)
                    Button("Back to input") { session.editInput() }
                        .disabled(session.hasRetainedCommand || session.savedCount > 0)
                }.padding(.trailing, 12)
            }.frame(minWidth: 200, idealWidth: 260)
            MacCaptureReview(session: session).frame(minWidth: 410, idealWidth: 480)
        }.disabled(busy)
    }

    private func close() {
        session?.cancel()
        dismiss()
    }

    private func reset() {
        session?.cancel()
        session = nil
        failure = nil
        image = nil
        data = nil
        crop = .full
        file = nil
    }

    private func open(_ url: URL) async {
        guard !busy, ledger.session === source else { return }
        reset()
        loading = true
        defer { loading = false }
        guard MacCaptureStart.supports(url) else { failure = "Choose a photo, PDF or text file."; return }
        if UTType(filenameExtension: url.pathExtension)?.conforms(to: .image) == true {
            do {
                let bytes = try await NativeSelectedFiles().read(
                    url, maximumBytes: VisionCaptureTextRecognizer.fileLimit)
                guard let preview = await NativeAttachmentImage.thumbnail(bytes, pixels: 1800)
                else { throw NativeCaptureFailure.unreadable }
                try Task.checkCancellation()
                image = preview
                data = bytes
            } catch NativeSelectedFileError.tooLarge {
                failure = "The file is larger than 10 MB."
                return
            } catch { failure = "Could not read the image."; return }
        }
        file = url
    }

    private func analyze() {
        guard let today, safe, !busy else { return }
        let kind: NativeCaptureSource = data != nil ? .receipt : (file == nil ? .text : .document)
        let next = NativeCaptureSession(
            source: kind, ledger: source,
            services: .init(
                onDevice: FoundationModelsCaptureExtractor(), recognizer: VisionCaptureTextRecognizer(),
                transcriber: nil), attachments: ledger.attachments)
        session = next
        failure = nil
        next.selectUnit(account ?? next.units.first?.id)
        if let data {
            next.readImage(data, crop: crop, today: today, locale: locale)
        } else if let file {
            next.readFile(file, today: today, locale: locale)
        } else {
            next.enter(text)
            next.analyze(today: today, locale: locale)
        }
    }

    private func save(_ session: NativeCaptureSession) {
        guard let today, safe, ledger.canSave, !busy else { return }
        working = true
        Task {
            defer { working = false }
            guard safe, ledger.canSave else { return }
            await ledger.changeRecords {
                let count = session.savedCount
                await session.save(today: today, locale: locale)
                guard session.savedCount > count else { return false }
                ledger.attachmentRevision = UUID()
                await ledger.entries.refresh()
                return true
            }
        }
    }
}

extension MacCapture {
    private func openDropped(_ url: URL) async {
        await open(url)
        if file != nil, failure == nil { analyze() }
    }

    static func message(_ error: NativeCaptureSession.Failure) -> LocalizedStringKey {
        switch error {
        case .documentTooLong, .capture(.tooLong): "The document is too long. Choose a shorter one."
        case .capture(.tooLarge): "The file is larger than 10 MB."
        case .capture(.locked): "Choose an unlocked PDF."
        case .capture(.tooManyPages): "Choose a PDF with up to 10 pages."
        case .capture: "No readable data. Choose another file or enter the record manually."
        case .noAccount: "Select an account."
        case .planSave: "The payment could not be scheduled. Retry to check the original request."
        case .unsaved, .save: "Could not confirm the save. Retry to check the original request."
        }
    }
}
