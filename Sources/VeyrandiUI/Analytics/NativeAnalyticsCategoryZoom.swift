#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    extension EnvironmentValues {
        @Entry var nativeCategoryZoom: Namespace.ID?
    }

    extension View {
        func nativeCategoryZoomSource(_ key: some Hashable, in namespace: Namespace.ID?) -> some View {
            modifier(NativeCategoryZoomSource(key: key, namespace: namespace))
        }

        func nativeCategoryZoomDestination(_ key: some Hashable, active: Bool) -> some View {
            modifier(NativeCategoryZoomDestination(key: key, active: active))
        }
    }

    private struct NativeCategoryZoomSource<Key: Hashable>: ViewModifier {
        let key: Key
        let namespace: Namespace.ID?

        func body(content: Content) -> some View {
            if let namespace {
                content.matchedTransitionSource(id: key, in: namespace) {
                    $0.background(Lumen.page)
                        .clipShape(RoundedRectangle(cornerRadius: Lumen.innerRadius, style: .continuous))
                }
            } else {
                content
            }
        }
    }

    private struct NativeCategoryZoomDestination<Key: Hashable>: ViewModifier {
        let key: Key
        let active: Bool
        @Environment(\.nativeCategoryZoom) private var namespace
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        func body(content: Content) -> some View {
            if !active {
                content
            } else if reduceMotion {
                content.navigationTransition(.crossFade)
            } else if let namespace {
                content.navigationTransition(.zoom(sourceID: key, in: namespace))
            } else {
                content
            }
        }
    }
#endif
