#if os(iOS)
    import SwiftUI

    /// The Ask AI page of the Analytics stack. It states that analysis is not available yet. It asks for no consent,
    /// requests no permission, and uses no network, so it is `refusal-only`.
    ///
    /// The page has no root toolbar, so the system back control shows.
    struct AskAIPage: View {
        var body: some View {
            ContentUnavailableView {
                Label {
                    Text.shell("Analysis is not available yet")
                        .accessibilityIdentifier("shell.askAI.unavailable")
                } icon: {
                    Image(systemName: "sparkles")
                }
            }
            .navigationTitle(Text.shell("Ask AI"))
            .toolbarTitleDisplayMode(.inline)
        }
    }
#endif
