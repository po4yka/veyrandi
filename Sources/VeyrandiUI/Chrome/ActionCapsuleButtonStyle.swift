#if os(iOS)
    import SwiftUI
    import UIKit

    /// The shape of a standalone text action (DESIGN.md §9, "Non-color cues"): a text label, with or without an icon,
    /// with no chevron, no underline and no fill of its own. The label uses the tint on a neutral capsule of the
    /// secondary system fill. A destructive role keeps the system red label.
    ///
    /// With Increase Contrast the system fill is denser and the tint on it falls below 7:1, so the capsule drops
    /// the fill and draws a tint stroke instead. The label then sits on the row background.
    ///
    /// Do not use it for toolbar and navigation-bar buttons, menu items, rows with a disclosure chevron, dialog
    /// buttons, or buttons that already have their own fill.
    struct ActionCapsuleButtonStyle: ButtonStyle {
        @Environment(\.isEnabled) private var isEnabled
        @Environment(\.colorSchemeContrast) private var contrast

        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .foregroundStyle(labelStyle(role: configuration.role))
                .padding(.vertical, 8)
                .padding(.horizontal, 16)
                .background {
                    if contrast == .increased {
                        Capsule().strokeBorder(.tint, lineWidth: 1)
                    } else {
                        Capsule().fill(Color(uiColor: .secondarySystemFill))
                    }
                }
                .opacity(configuration.isPressed ? 0.6 : 1)
                // The capsule can be shorter than the minimum hit target. The frame keeps 44 points.
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }

        private func labelStyle(role: ButtonRole?) -> AnyShapeStyle {
            if !isEnabled { return AnyShapeStyle(.tertiary) }
            if role == .destructive { return AnyShapeStyle(.red) }
            return AnyShapeStyle(.tint)
        }
    }

    extension ButtonStyle where Self == ActionCapsuleButtonStyle {
        /// A neutral capsule with a tint label for a standalone text action.
        static var actionCapsule: ActionCapsuleButtonStyle { ActionCapsuleButtonStyle() }
    }
#endif
