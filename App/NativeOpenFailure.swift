import SwiftUI
import VeyrandiUI

struct NativeOpenFailure: View {
    let isExample: Bool
    let reset: (() -> Void)?
    let retry: () -> Void
    let opening: Bool
    let leavingExample: Bool
    let restore: NativeDataRestoreSession?
    @State private var restoring = false

    var body: some View {
        ContentUnavailableView {
            Label {
                if isExample {
                    Text(
                        "The example could not be opened. Your data is kept.",
                        bundle: Bundle.veyrandiUI)
                } else {
                    Text("Your records could not be opened.", bundle: Bundle.veyrandiUI)
                }
            } icon: {
                Image(systemName: "exclamationmark.circle")
            }
        } description: {
            if restore != nil {
                Text(
                    "A restore makes a new space from a backup. The files that cannot be opened stay on this device.",
                    bundle: Bundle.veyrandiUI)
            }
        } actions: {
            if let reset {
                Button(action: reset) {
                    Text("Reset example", bundle: Bundle.veyrandiUI)
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.example.reset")
                .disabled(opening || leavingExample)
            } else {
                Button(action: retry) {
                    Text("Retry", bundle: Bundle.veyrandiUI)
                }
                .buttonStyle(.actionCapsule)
                .disabled(opening)
                if restore != nil {
                    Button {
                        restoring = true
                    } label: {
                        Text("Restore local backup", bundle: Bundle.veyrandiUI)
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.data.restore.recover")
                    .disabled(opening)
                }
            }
        }
        .sheet(isPresented: $restoring, onDismiss: openRestored) {
            if let restore { NativeDataRestoreSheet(session: restore) }
        }
    }

    private func openRestored() {
        if restore?.accepted != nil { retry() }
    }
}
