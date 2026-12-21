#if os(iOS)
    import CoreGraphics
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation
    import Vision
    import VisionKit

    struct NativeSyncKitSheet: View {
        let kit: NativeSyncRecoveryKit
        let care: NativeSyncCare
        let now: @Sendable () -> Date
        let done: () -> Void
        @State private var check = ""
        @State private var code: CGImage?
        @State private var codes: NativeSyncKitCodes?

        var body: some View {
            NavigationStack {
                LumenForm {
                    kitSection
                    Section {
                        TextField(text: $check) { Text.shell("Last 6 characters").foregroundStyle(Lumen.secondaryInk) }
                            .textInputAutocapitalization(.never).autocorrectionDisabled()
                            .accessibilityIdentifier("native.sync.kitCheck")
                    } header: {
                        Text.shell("Confirm that you saved it")
                    }
                }
                .task {
                    code = kit.qrCode
                    codes = await care.codes(of: kit)
                }
                .navigationTitle(Text.shell("Recovery kit"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            done()
                        } label: {
                            Text.shell("Done")
                        }
                        .disabled(check.trimmingCharacters(in: .whitespaces) != String(kit.text.suffix(6)))
                        .accessibilityIdentifier("native.sync.kitDone")
                    }
                }
                .interactiveDismissDisabled()
            }
            .nativeLargeFormSheet()
        }

        private var kitSection: some View {
            Section {
                if let code {
                    Image(code, scale: 1, label: Text.shell("QR code of the recovery kit"))
                        .interpolation(.none).resizable().scaledToFit()
                        .padding(12).background(.white)
                        .frame(maxWidth: 220).frame(maxWidth: .infinity)
                        .accessibilityIdentifier("native.sync.kitCode")
                }
                Text(verbatim: kit.text)
                    .font(Font.allo(.body).monospacedDigit())
                    .accessibilityIdentifier("native.sync.kit")
                if let codes {
                    LabeledContent {
                        Text(verbatim: codes.kitCode.text).font(Font.allo(.body).monospacedDigit())
                    } label: {
                        Text.shell("Kit code")
                    }
                    .accessibilityIdentifier("native.sync.kitCodeText")
                    LabeledContent {
                        Text(verbatim: codes.copyCheck.text).font(Font.allo(.body).monospacedDigit())
                    } label: {
                        Text.shell("Copy check")
                    }
                    .accessibilityIdentifier("native.sync.copyCheck")
                }
                Button {
                    UIPasteboard.general.setItems(
                        [[UIPasteboard.typeAutomatic: kit.text]],
                        options: [.localOnly: true, .expirationDate: now().addingTimeInterval(120)])
                } label: {
                    Text.shell("Copy")
                }
            } footer: {
                VStack(alignment: .leading, spacing: 6) {
                    if care.question != nil {
                        Text.shell(
                            """
                            This is the kit of the copy of this device. It is not the answer to the question on \
                            this device.
                            """
                        )
                    }
                    Text.shell("Keep this kit in a safe place, such as a password manager.")
                    Text.shell("You need it to open this book on another device.")
                }
            }
        }
    }

    struct NativeSyncJoinSheet: View {
        let session: NativeSyncSession
        @Environment(\.dismiss) private var dismiss
        @State private var text = ""
        @State private var scanning = false
        @State private var scanFailed = false

        var body: some View {
            NavigationStack {
                LumenForm {
                    kitSection
                    if scanFailed { Text.shell("Could not use the camera. Check camera access in Settings.") }
                    if let failure = session.failure { Text.shell(NativeSyncSettings.message(failure)) }
                }
                .navigationTitle(Text.shell("Join with a recovery kit"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Cancel")
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            Task { if await session.join(text: text) { dismiss() } }
                        } label: {
                            Text.shell("Join")
                        }
                        .disabled(text.isEmpty || session.busy)
                        .accessibilityIdentifier("native.sync.joinConfirm")
                    }
                }
                .sheet(isPresented: $scanning) { scanner }
            }
        }

        private var scanner: some View {
            NavigationStack {
                NativeSyncKitScanner { found in
                    text = found
                    scanning = false
                } fail: {
                    scanFailed = true
                    scanning = false
                }
                .ignoresSafeArea()
                .navigationTitle(Text.shell("Scan the QR code"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            scanning = false
                        } label: {
                            Text.shell("Cancel")
                        }
                    }
                }
            }
        }

        private var kitSection: some View {
            Section {
                TextField(text: $text, axis: .vertical) {
                    Text.shell("Recovery kit").foregroundStyle(Lumen.secondaryInk)
                }
                .font(Font.allo(.body).monospacedDigit())
                .textInputAutocapitalization(.never).autocorrectionDisabled()
                .accessibilityIdentifier("native.sync.joinText")
                if DataScannerViewController.isSupported {
                    Button {
                        scanFailed = false
                        scanning = true
                    } label: {
                        Text.shell("Scan the QR code")
                    }
                    .accessibilityIdentifier("native.sync.joinScan")
                }
            } footer: {
                VStack(alignment: .leading, spacing: 6) {
                    Text.shell("Scan or paste the kit from the device that turned on sync.")
                    Text.shell("A kit for another book opens that book here as a new book.")
                }
            }
        }
    }

    struct NativeSyncKitScanner: UIViewControllerRepresentable {
        let found: @MainActor (String) -> Void
        let fail: @MainActor () -> Void

        func makeUIViewController(context: UIViewControllerRepresentableContext<Self>) -> DataScannerViewController {
            let scanner = DataScannerViewController(
                recognizedDataTypes: [.barcode(symbologies: [.qr])], isHighlightingEnabled: true)
            scanner.delegate = context.coordinator
            let delegate = context.coordinator
            Task { @MainActor in
                guard !delegate.stopped else { return }
                do { try scanner.startScanning() } catch { fail() }
            }
            return scanner
        }

        func updateUIViewController(
            _ scanner: DataScannerViewController, context: UIViewControllerRepresentableContext<Self>
        ) {}

        static func dismantleUIViewController(_ scanner: DataScannerViewController, coordinator: ScanDelegate) {
            coordinator.stopped = true
            scanner.stopScanning()
        }

        func makeCoordinator() -> ScanDelegate { ScanDelegate(parent: self) }

        @MainActor
        final class ScanDelegate: NSObject, @MainActor DataScannerViewControllerDelegate {
            let parent: NativeSyncKitScanner
            var stopped = false
            init(parent: NativeSyncKitScanner) { self.parent = parent }

            func dataScanner(
                _ scanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]
            ) {
                for case .barcode(let code) in addedItems {
                    guard let text = code.payloadStringValue, Self.isKit(text) else {
                        continue
                    }
                    scanner.stopScanning()
                    parent.found(text)
                    return
                }
            }

            private static func isKit(_ text: String) -> Bool {
                do {
                    _ = try NativeSyncRecoveryKit(text: text)
                    return true
                } catch {
                    return false
                }
            }

            func dataScanner(
                _ scanner: DataScannerViewController,
                becameUnavailableWithError error: DataScannerViewController.ScanningUnavailable
            ) {
                parent.fail()
            }
        }
    }
#endif
