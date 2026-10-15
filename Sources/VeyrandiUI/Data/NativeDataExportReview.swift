#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    struct NativeDataRecoveryReview: View {
        let session: NativeDataExportSession
        let delivery: NativeDataDeliverySnapshot
        @Binding var keptCode: Bool
        var body: some View {
            Section {
                if case .protectedBackup(let backup) = delivery.prepared.payload {
                    Text.shell("Save the recovery code separately. The backup cannot be opened without it.")
                    Text(verbatim: backup.recoveryCode.displayText)
                        .font(.body.monospaced()).textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("native.data.backup.recoveryCode")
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
            } header: {
                Text.shell("Recovery code")
            }
        }
    }
    struct NativeDataDeliveryStatus: View {
        let state: NativeDataDeliveryState
        var body: some View {
            switch state {
            case .awaitingReview: Text.shell("Review the file before delivery.")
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
