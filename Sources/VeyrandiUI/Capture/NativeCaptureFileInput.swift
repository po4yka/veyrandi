#if os(iOS)
    import SwiftUI
    import UniformTypeIdentifiers
    import VeyrandiApplication
    import VeyrandiCore

    /// File import of an invoice, a bill, or a statement: a PDF, an image, or a text file, read on this iPhone.
    struct NativeCaptureFileInput: View {
        @Bindable var session: NativeCaptureSession
        let today: FinancialDate
        @Environment(\.locale) private var locale
        @State private var picking = false

        var body: some View {
            Form {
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
                        Text.shell("A statement gives one draft per row. Use Import a bank file for CSV, OFX, or QIF.")
                        NativeCapturePathCaption(session: session)
                        NativeCaptureFailureText(failure: session.failure)
                    }
                }
                NativeCaptureRoutePicker(session: session)
                NativeCaptureProgress(session: session)
            }
            .fileImporter(isPresented: $picking, allowedContentTypes: [.pdf, .image, .plainText]) { result in
                if case .success(let url) = result { session.readFile(url, today: today, locale: locale) }
            }
        }
    }
#endif
