#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeDataRecoveryReview: View {
        let session: NativeDataExportSession
        let delivery: NativeDataDeliverySnapshot
        @Binding var keptCode: Bool
        var body: some View {
            Section {
                if case .protectedBackup(let backup) = delivery.prepared.payload {
                    Text.shell("Save the recovery code separately. The backup cannot be opened without it.")
                    NativeRecoveryCodeView(
                        code: backup.recoveryCode.displayText, identifier: "native.data.backup.recoveryCode",
                        now: session.now)
                    Toggle(isOn: $keptCode) { Text.shell("I have kept the recovery code") }
                        .accessibilityIdentifier("native.data.backup.codeKept")
                    Button {
                        Task { await session.confirmRecoveryCode(backup.recoveryCode) }
                    } label: {
                        Text.shell("Continue to save backup")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(!keptCode || session.isBusy || !session.canDisclose)
                    .accessibilityIdentifier("native.data.backup.recovery.confirm")
                }
                Button {
                    Task { await session.clearReview() }
                } label: {
                    Text.shell("Keep review for later")
                }
                .buttonStyle(.actionCapsule)
                .disabled(session.isBusy)
                NativeDataExportDiscard(session: session, delivery: delivery)
            } header: {
                Text.shell("Recovery code")
            }
        }
    }
    struct NativeDataExportDiscard: View {
        let session: NativeDataExportSession
        let delivery: NativeDataDeliverySnapshot
        @State private var asking = false

        var body: some View {
            Button(role: .destructive) {
                asking = true
            } label: {
                Text.shell("Delete prepared file")
            }
            .buttonStyle(.actionCapsule)
            .disabled(session.isBusy || !session.canDisclose)
            .accessibilityIdentifier("native.data.export.discard")
            .nativeExportDiscard(
                isPresented: $asking, hasCode: !delivery.prepared.payload.requiresReadableReview
            ) { await session.discard(artifactID: delivery.prepared.id) }
        }
    }

    extension View {
        func nativeExportDiscard(
            isPresented: Binding<Bool>, hasCode: Bool, discard: @escaping @MainActor () async -> Void
        ) -> some View {
            confirmationDialog(
                Text.shell("Delete this prepared file?"), isPresented: isPresented, titleVisibility: .visible
            ) {
                Button(role: .destructive) {
                    Task { await discard() }
                } label: {
                    Text.shell("Delete prepared file")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.data.export.discard.confirm")
            } message: {
                Text.shell(
                    hasCode
                        ? "Your records stay. If you saved this backup, keep its code: the code here is deleted."
                        : "Your records stay."
                )
            }
        }
    }

    struct NativeDataExportContents: View {
        let delivery: NativeDataDeliverySnapshot

        var body: some View {
            Section {
                families
            } header: {
                Text.shell("What is in this file")
            }
        }

        @ViewBuilder private var families: some View {
            if case .recordCSV = delivery.prepared.payload {
                Text.shell(
                    "CSV contains opening balances, account movements and category allocations."
                )
                Text.shell("CSV cannot restore drafts, settings or financial history.")
                Text.shell("Attachment files are not in this file. Use an encrypted backup to keep them.")
            } else {
                Text.shell("Records and their history, drafts, pending changes, analysis history, and settings")
                NativeDataExportAttachments(delivery: delivery)
                LabeledContent {
                    Text(delivery.prepared.archive.protectedRestores.count, format: .number).foregroundStyle(
                        Lumen.secondaryInk)
                } label: {
                    Text.shell("Pending restores")
                }
                NavigationLink {
                    NativeDataDeliveryEvidence(
                        records: delivery.prepared.archive.deliveryHistory
                            + delivery.prepared.archive.books.flatMap {
                                $0.importedSources.flatMap(\.deliveryHistory)
                            })
                } label: {
                    Text.shell("Prepared file history")
                }
                .accessibilityIdentifier("native.data.export.evidence")
                Text.shell("Recovery codes, passwords, keys, and cloud delivery are not in this file.")
            }
        }
    }

    struct NativeDataExportAttachments: View {
        let delivery: NativeDataDeliverySnapshot
        var body: some View {
            if case .protectedBackup = delivery.prepared.payload {
                let attachments = delivery.prepared.archive.books.flatMap(\.attachments)
                LabeledContent {
                    Text(attachments.count, format: .number).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Attachments")
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.data.export.attachments")
                if !attachments.isEmpty {
                    LabeledContent {
                        Text(
                            attachments.reduce(Int64(0)) { $0 + Int64($1.attachment.attachment.descriptor.byteCount) },
                            format: .byteCount(style: .file)
                        ).foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Attachment size")
                    }
                }
            } else {
                Text.shell("Attachment files are not in this file. Use an encrypted backup to keep them.")
            }
        }
    }
    struct NativeDataDeliveryStatus: View {
        let state: NativeDataDeliveryState
        var body: some View {
            switch state {
            case .awaitingReview: Text.shell("Review the file before you share it.")
            case .ready: Text.shell("Ready to choose a local destination.")
            case .delivering: Text.shell("Waiting for file delivery.")
            case .completed:
                Text.shell("File saved and verified.")
                    .accessibilityIdentifier("native.data.export.verified")
            case .failed: Text.shell("File delivery failed. The original prepared file is kept.")
            case .cancelled: Text.shell("Export was cancelled. The original prepared file is kept.")
            case .unknown: Text.shell("Delivery outcome is unknown. Retry keeps the original file.")
            }
        }
    }
#endif
