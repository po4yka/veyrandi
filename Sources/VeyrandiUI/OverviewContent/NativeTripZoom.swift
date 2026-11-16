#if os(iOS)
    import SwiftUI

    extension EnvironmentValues {
        /// The namespace of the destination stack, so a context card and its trip page share one zoom.
        @Entry var nativeTripZoom: Namespace.ID?
    }

    extension View {
        /// Marks the context card as the source of the zoom to its trip page (DESIGN.md section 10).
        func nativeTripZoomSource(_ tripID: UUID, in namespace: Namespace.ID?) -> some View {
            modifier(NativeTripZoomSource(tripID: tripID, namespace: namespace))
        }

        /// Opens the trip page with the zoom from its card. Reduce Motion gets the system reduced transition.
        func nativeTripZoomDestination(_ tripID: UUID, in namespace: Namespace.ID?) -> some View {
            modifier(NativeTripZoomDestination(tripID: tripID, namespace: namespace))
        }
    }

    enum NativeTripZoomID {
        static func source(_ tripID: UUID) -> String { "trip.cover.\(tripID.uuidString)" }
    }

    private struct NativeTripZoomSource: ViewModifier {
        let tripID: UUID
        let namespace: Namespace.ID?

        func body(content: Content) -> some View {
            if let namespace {
                content.matchedTransitionSource(id: NativeTripZoomID.source(tripID), in: namespace) {
                    $0.clipShape(RoundedRectangle(cornerRadius: Lumen.innerRadius, style: .continuous))
                }
            } else {
                content
            }
        }
    }

    private struct NativeTripZoomDestination: ViewModifier {
        let tripID: UUID
        let namespace: Namespace.ID?

        func body(content: Content) -> some View {
            if let namespace {
                content.navigationTransition(.zoom(sourceID: NativeTripZoomID.source(tripID), in: namespace))
            } else {
                content
            }
        }
    }
#endif
