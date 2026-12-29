#if os(iOS)
    import SwiftUI

    struct LumenHold: UIGestureRecognizerRepresentable {
        let moved: (CGPoint) -> Void
        var ended: () -> Void = {}

        func makeUIGestureRecognizer(context: Context) -> UILongPressGestureRecognizer {
            let recognizer = UILongPressGestureRecognizer()
            recognizer.minimumPressDuration = 0.25
            return recognizer
        }

        func handleUIGestureRecognizerAction(_ recognizer: UILongPressGestureRecognizer, context: Context) {
            switch recognizer.state {
            case .began, .changed: moved(context.converter.localLocation)
            case .ended, .cancelled, .failed: ended()
            default: break
            }
        }
    }
#endif
