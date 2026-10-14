#if os(iOS)
    import Foundation
    import SwiftUI
    import UniformTypeIdentifiers
    import VeyrandiApplication

    /// Stable presenter outside lazy List rows. Every callback captures this immutable attempt.
    struct NativeDataFileExporter: View {
        let attempt: NativeDataDeliveryAttempt
        let delivery: NativeDataDeliverySnapshot
        let onOutcome: (NativeDataDeliveryOutcome) -> Void
        let onSaved: (URL) -> Void
        @State private var presented = false
        private var type: UTType {
            switch delivery.prepared.payload {
            case .json: .json
            case .recordCSV: .commaSeparatedText
            case .protectedBackup: .data
            }
        }
        var body: some View {
            Color.clear
                .fileExporter(
                    isPresented: $presented, document: NativeDataFileDocument(bytes: attempt.bytes),
                    contentTypes: [type], defaultFilename: delivery.prepared.suggestedFilename,
                    onCompletion: { result in
                        switch result {
                        case .success(let destination): onSaved(destination)
                        case .failure: onOutcome(.failed)
                        }
                    }, onCancellation: { onOutcome(.cancelled) }
                )
                .task { presented = true }
        }
    }
    struct NativeDataFileDocument: FileDocument {
        static var readableContentTypes: [UTType] { [.json, .commaSeparatedText, .data] }
        let bytes: Data
        init(bytes: Data) { self.bytes = bytes }
        init(configuration: ReadConfiguration) throws {
            guard let bytes = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
            self.bytes = bytes
        }
        func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
            FileWrapper(regularFileWithContents: bytes)
        }
    }
#endif
