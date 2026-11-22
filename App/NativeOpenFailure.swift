import SwiftUI
import VeyrandiUI

/// Shown when the financial mount cannot open a book. The example offers a reset; a personal book offers Retry.
struct NativeOpenFailure: View {
    let isExample: Bool
    /// Nil outside the example.
    let reset: (() -> Void)?
    let retry: () -> Void
    let opening: Bool
    let leavingExample: Bool

    var body: some View {
        ContentUnavailableView {
            Label {
                if isExample {
                    Text(
                        "The example could not be opened. Your data is kept.",
                        bundle: VeyrandiTypography.localizationBundle)
                } else {
                    Text("Your records could not be opened.", bundle: VeyrandiTypography.localizationBundle)
                }
            } icon: {
                Image(systemName: "exclamationmark.circle")
            }
        } actions: {
            if let reset {
                Button(action: reset) {
                    Text("Reset example", bundle: VeyrandiTypography.localizationBundle)
                }
                .accessibilityIdentifier("native.example.reset")
                .disabled(opening || leavingExample)
            } else {
                Button(action: retry) {
                    Text("Retry", bundle: VeyrandiTypography.localizationBundle)
                }
                .disabled(opening)
            }
        }
    }
}
