#if os(iOS)
    import SwiftUI

    /// The frame of every sheet: a navigation stack with an inline title and the system Close control.
    ///
    /// The close role gives the system glyph, the system accessibility label, and its localization. The body sets
    /// its own title. The sheet has its own privacy cover, because a cover on the container sits below a sheet.
    struct SheetScaffold<Content: View>: View {
        @Environment(\.dismiss) private var dismiss
        private let content: Content

        init(@ViewBuilder content: () -> Content) {
            self.content = content()
        }

        var body: some View {
            NavigationStack {
                content
                    .toolbarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(role: .close) {
                                dismiss()
                            }
                            .accessibilityIdentifier("shell.sheet.close")
                        }
                    }
            }
            .privacyCover()
        }
    }
#endif
