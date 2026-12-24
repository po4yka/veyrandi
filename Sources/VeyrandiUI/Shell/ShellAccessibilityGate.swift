#if os(iOS)
    import SwiftUI
    import UIKit

    struct ShellAccessibilityGate: UIViewRepresentable {
        let isHidden: Bool

        func makeUIView(context: Context) -> ShellAccessibilityGateView {
            let view = ShellAccessibilityGateView()
            view.isUserInteractionEnabled = false
            return view
        }

        func updateUIView(_ view: ShellAccessibilityGateView, context: Context) {
            view.hidesShell = isHidden
        }
    }

    final class ShellAccessibilityGateView: UIView {
        var hidesShell = false {
            didSet { apply() }
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            apply()
        }

        private func apply() {
            guard window != nil else { return }
            let tabs = sequence(first: self as UIResponder, next: \.next).first { $0 is UITabBarController }
            (tabs as? UITabBarController)?.view.accessibilityElementsHidden = hidesShell
        }
    }
#endif
