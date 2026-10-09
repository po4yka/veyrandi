#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    /// The opaque cover that hides the app while the scene is not active and amounts are hidden. It shows the app name
    /// only: no space, destination, amount, or chrome.
    struct PrivacyCover: View {
        var body: some View {
            Text(verbatim: AppIdentity.name)
                .font(.title.weight(.semibold))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background { Color(uiColor: .systemBackground).ignoresSafeArea() }
                .accessibilityIdentifier("shell.privacy.cover")
        }
    }

    /// Covers the content while the policy asks for it and hides the content from assistive technology. The cover
    /// appears at once. Its removal fades out over the duration of the policy, and at once under Reduce Motion.
    private struct PrivacyCoverModifier: ViewModifier {
        @Environment(\.scenePhase) private var scenePhase
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.amountsHidden) private var amountsHidden

        func body(content: Content) -> some View {
            let covered = PrivacyCoverPolicy.isCovered(phase: scenePhase, amountsHidden: amountsHidden)
            content
                .accessibilityHidden(covered)
                .overlay {
                    ZStack {
                        if covered {
                            PrivacyCover().transition(.opacity)
                        }
                    }
                    .animation(covered ? nil : removal, value: covered)
                }
        }

        /// The animation of the removal, or `nil` when the policy asks for none.
        private var removal: Animation? {
            let duration = PrivacyCoverPolicy.removalDuration(reduceMotion: reduceMotion)
            return duration > 0 ? .easeOut(duration: duration) : nil
        }
    }

    extension View {
        /// Covers this view with the privacy cover while the scene is not active and amounts are hidden.
        func privacyCover() -> some View {
            modifier(PrivacyCoverModifier())
        }
    }
#endif
