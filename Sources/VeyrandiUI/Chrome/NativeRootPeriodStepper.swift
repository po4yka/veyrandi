#if os(iOS)
    import SwiftUI

    /// Previous, the period name, and Next on the trailing side of the space Menu of a root.
    struct NativeRootPeriodStepper<Name: View>: View {
        /// The prefix of the identifiers: `<prefix>.previous` and `<prefix>.next`.
        let identifier: String
        let canStepBack: Bool
        let canStepForward: Bool
        var backLabel: Text = Text.shell("Previous month")
        var forwardLabel: Text = Text.shell("Next month")
        let step: (Int) -> Void
        @ViewBuilder let name: () -> Name

        var body: some View {
            HStack(spacing: 0) {
                button(-1, enabled: canStepBack, label: backLabel)
                // A List section header would draw the name in its secondary style.
                name().font(.subheadline.weight(.semibold)).monospacedDigit().foregroundStyle(Color.primary)
                button(1, enabled: canStepForward, label: forwardLabel)
            }
            .buttonStyle(.borderless)
        }

        private func button(_ delta: Int, enabled: Bool, label: Text) -> some View {
            Button {
                step(delta)
            } label: {
                Image(systemName: delta < 0 ? "chevron.left" : "chevron.right").frame(width: 44, height: 44)
            }
            .disabled(!enabled)
            .accessibilityLabel(label)
            .accessibilityIdentifier("\(identifier).\(delta < 0 ? "previous" : "next")")
        }
    }
#endif
