#if os(iOS)
    import SwiftUI

    private struct NativeFieldKeyboardModifier: ViewModifier {
        let type: UIKeyboardType
        @Environment(\.multilineTextAlignment) private var alignment

        private var followsLayout: Bool {
            alignment != .trailing && [.decimalPad, .numberPad, .numbersAndPunctuation].contains(type)
        }

        func body(content: Content) -> some View {
            content.keyboardType(type).writingDirection(strategy: followsLayout ? .layoutBased : .default)
        }
    }

    extension View {
        func fieldKeyboard(_ type: UIKeyboardType) -> some View {
            modifier(NativeFieldKeyboardModifier(type: type))
        }
    }
#endif
