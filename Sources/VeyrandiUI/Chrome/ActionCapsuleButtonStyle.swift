#if os(iOS)
    public import SwiftUI
    import UIKit
    import VeyrandiPresentation

    public struct ActionCapsuleButtonStyle: ButtonStyle {
        @Environment(\.isEnabled) private var isEnabled
        @Environment(\.colorSchemeContrast) private var contrast

        public init() {}

        public func makeBody(configuration: Configuration) -> some View {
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
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }

        private func labelStyle(role: ButtonRole?) -> AnyShapeStyle {
            if !isEnabled { return AnyShapeStyle(.tertiary) }
            if role == .destructive { return AnyShapeStyle(Lumen.overspend) }
            return AnyShapeStyle(.tint)
        }
    }

    extension ButtonStyle where Self == ActionCapsuleButtonStyle {
        public static var actionCapsule: ActionCapsuleButtonStyle { ActionCapsuleButtonStyle() }
    }
#endif
