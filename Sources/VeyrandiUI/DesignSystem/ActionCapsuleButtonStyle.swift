#if os(iOS)
    public import SwiftUI
    import UIKit
    import VeyrandiPresentation

    public struct ActionCapsuleButtonStyle: ButtonStyle {
        @Environment(\.isEnabled) private var isEnabled
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.nativePalette) private var palette
        @Environment(\.dynamicTypeSize) private var textSize
        private let selected: Bool

        public init() { self.init(selected: false) }

        init(selected: Bool) { self.selected = selected }

        private var filled: Bool { selected && isEnabled }
        private var shape: RoundedRectangle {
            RoundedRectangle(cornerRadius: textSize.isAccessibilitySize ? 20 : .greatestFiniteMagnitude)
        }

        public func makeBody(configuration: Configuration) -> some View {
            HStack(spacing: 0) {
                Text(verbatim: "")
                configuration.label
                    .environment(\.lumenCapsule, true)
                    .foregroundStyle(labelStyle(role: configuration.role))
                    .padding(.vertical, 8)
                    .padding(.horizontal, 16)
            }
            .background {
                if filled {
                    shape.fill(.tint)
                } else if contrast == .increased {
                    shape.strokeBorder(.tint, lineWidth: 1)
                } else {
                    shape.fill(Color(uiColor: .secondarySystemFill))
                }
            }
            .opacity(configuration.isPressed ? 0.6 : 1)
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Rectangle())
        }

        private func labelStyle(role: ButtonRole?) -> AnyShapeStyle {
            if !isEnabled { return AnyShapeStyle(.tertiary) }
            if selected { return AnyShapeStyle(ShellTint.ink(for: palette)) }
            if role == .destructive { return AnyShapeStyle(Lumen.overspend) }
            return AnyShapeStyle(.tint)
        }
    }

    extension ButtonStyle where Self == ActionCapsuleButtonStyle {
        public static var actionCapsule: ActionCapsuleButtonStyle { ActionCapsuleButtonStyle() }
    }
#endif
