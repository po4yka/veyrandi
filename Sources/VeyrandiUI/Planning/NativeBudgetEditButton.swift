#if os(iOS)
    import SwiftUI
    import UIKit

    /// UIKit owns the toolbar title and its foreground together at this native accessibility boundary.
    struct NativeBudgetEditButton: UIViewRepresentable {
        let title: String
        let action: @MainActor () -> Void
        @Environment(\.isEnabled) private var isEnabled

        func makeCoordinator() -> Coordinator { Coordinator(action: action) }

        func makeUIView(context: Context) -> UIButton {
            let button = UIButton(configuration: .plain())
            button.accessibilityIdentifier = "native.budget.edit"
            button.addAction(
                UIAction { [weak coordinator = context.coordinator] _ in coordinator?.action() },
                for: .primaryActionTriggered)
            return button
        }

        func updateUIView(_ button: UIButton, context: Context) {
            context.coordinator.action = action
            var configuration = UIButton.Configuration.plain()
            configuration.title = title
            configuration.baseForegroundColor = .label
            configuration.titleLineBreakMode = .byWordWrapping
            button.configuration = configuration
            button.titleLabel?.adjustsFontForContentSizeCategory = true
            button.titleLabel?.numberOfLines = 0
            button.isEnabled = isEnabled
        }

        func sizeThatFits(_: ProposedViewSize, uiView: UIButton, context _: Context) -> CGSize? {
            let size = uiView.intrinsicContentSize
            return CGSize(width: max(44, size.width), height: max(44, size.height))
        }

        @MainActor
        final class Coordinator {
            var action: @MainActor () -> Void
            init(action: @escaping @MainActor () -> Void) { self.action = action }
        }
    }
#endif
