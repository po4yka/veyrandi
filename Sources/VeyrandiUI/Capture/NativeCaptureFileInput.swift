#if os(iOS)
    import CoreTransferable
    import SwiftUI
    import UniformTypeIdentifiers
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeCaptureFileInput: View {
        @Bindable var session: NativeCaptureSession
        let today: FinancialDate
        let openForm: (NativeEntryDraft, @escaping @MainActor () -> Void) -> Void
        @Environment(\.locale) private var locale
        @State private var picking = false
        @State private var bankFile: BankFile?

        private struct BankFile: Identifiable {
            let id = UUID()
            let url: URL
        }

        var body: some View {
            LumenForm {
                Section {
                    Button {
                        picking = true
                    } label: {
                        Label {
                            Text.shell("Choose a file")
                        } icon: {
                            Image(systemName: "doc")
                        }
                    }
                    .disabled(session.busy)
                    .accessibilityIdentifier("native.capture.file.choose")
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text.shell("Choose an invoice, a bill, or a statement: a PDF, an image, or text, up to 10 MB.")
                        Text.shell(
                            "A statement gives one draft per row. A CSV, a workbook, OFX, or QIF opens in bank import.")
                        NativeCapturePathCaption(session: session)
                        NativeCaptureFailureText(failure: session.failure)
                    }
                }
                NativeCaptureFormFallback(session: session, today: today, openForm: openForm)
                NativeCaptureRoutePicker(session: session)
                NativeCaptureProgress(session: session)
            }
            .fileImporter(
                isPresented: $picking,
                allowedContentTypes: [.pdf, .image, .plainText] + NativeBankImportFileStep.contentTypes
            ) { result in
                guard case .success(let url) = result else { return }
                if url.pathExtension.lowercased() != "txt",
                    NativeBankFileFormat(fileExtension: url.pathExtension) != nil
                {
                    bankFile = BankFile(url: url)
                } else {
                    session.readFile(url, today: today, locale: locale)
                }
            }
            .fullScreenCover(item: $bankFile) { NativeBankImportSheet(chosen: $0.url) }
        }
    }

    struct NativeDroppedFile: Transferable {
        let receipt: ShellDroppedReceipt?

        static var transferRepresentation: some TransferRepresentation {
            FileRepresentation(importedContentType: .item) { received in
                Self(receipt: receipt(from: received.file))
            }
        }

        static func receipt(from file: URL) -> ShellDroppedReceipt? {
            guard let type = UTType(filenameExtension: file.pathExtension) else { return nil }
            let pdf = type.conforms(to: .pdf)
            guard pdf || type.conforms(to: .image) else { return nil }
            do {
                let source = try FileHandle(forReadingFrom: file)
                defer {
                    do { try source.close() } catch { NativeFailureLog.record("close dropped receipt", error) }
                }
                let limit = NativeAttachmentImage.readLimit
                guard let data = try source.read(upToCount: limit + 1), !data.isEmpty else {
                    return .failed(.unreadable)
                }
                guard data.count <= limit else { return .failed(.tooLarge) }
                return pdf ? .pdf(data, name: file.deletingPathExtension().lastPathComponent) : .image(data)
            } catch {
                NativeFailureLog.record("read dropped receipt", error)
                return .failed(.unreadable)
            }
        }

        static let folder = URL.temporaryDirectory.appending(path: "DroppedReceipts", directoryHint: .isDirectory)

        static func write(_ data: Data, name: String) throws -> URL {
            clearFolder()
            let place = folder.appending(path: UUID().uuidString, directoryHint: .isDirectory)
            try FileManager.default.createDirectory(at: place, withIntermediateDirectories: true)
            let file = place.appending(path: name.isEmpty ? "Receipt" : name).appendingPathExtension("pdf")
            try data.write(to: file, options: .completeFileProtection)
            return file
        }

        static func clearFolder() {
            guard FileManager.default.fileExists(atPath: folder.path) else { return }
            do { try FileManager.default.removeItem(at: folder) } catch {
                NativeFailureLog.record("remove dropped receipts", error)
            }
        }
    }
#endif
