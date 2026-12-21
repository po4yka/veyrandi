#if os(iOS)
    import SwiftUI

    struct NativeShowAmountsButton: View {
        let identifier: String
        @Environment(ShellState.self) private var shell

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                Button {
                    shell.setAmountsHidden(false)
                } label: {
                    Text.shell("Show amounts")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier(identifier)
                Text.shell("Shows amounts across the app.").font(Font.allo(.footnote)).foregroundStyle(Color.primary)
            }
        }
    }
#endif
