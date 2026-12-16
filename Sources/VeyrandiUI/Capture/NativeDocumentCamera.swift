#if os(iOS)
    import SwiftUI
    import VisionKit

    struct NativeDocumentCamera: UIViewControllerRepresentable {
        let finish: @MainActor (VNDocumentCameraScan) -> Void
        let cancel: @MainActor () -> Void
        let fail: @MainActor () -> Void

        func makeUIViewController(
            context: UIViewControllerRepresentableContext<Self>
        ) -> VNDocumentCameraViewController {
            let controller = VNDocumentCameraViewController()
            controller.delegate = context.coordinator
            return controller
        }

        func updateUIViewController(
            _ controller: VNDocumentCameraViewController, context: UIViewControllerRepresentableContext<Self>
        ) {}

        func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

        @MainActor
        final class Coordinator: NSObject, @MainActor VNDocumentCameraViewControllerDelegate {
            let parent: NativeDocumentCamera
            init(parent: NativeDocumentCamera) { self.parent = parent }

            func documentCameraViewController(
                _ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan
            ) {
                parent.finish(scan)
            }

            func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
                parent.cancel()
            }

            func documentCameraViewController(
                _ controller: VNDocumentCameraViewController, didFailWithError error: any Error
            ) {
                parent.fail()
            }
        }
    }
#endif
