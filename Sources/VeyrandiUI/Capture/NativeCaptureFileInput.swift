#if os(iOS)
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
#endif
