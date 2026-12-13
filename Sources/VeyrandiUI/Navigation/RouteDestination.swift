#if os(iOS)
    import SwiftUI

    @MainActor @Observable
    final class RouteDestination {
        let render: @MainActor (ShellRoute) -> AnyView

        init(render: @escaping @MainActor (ShellRoute) -> AnyView) {
            self.render = render
        }
    }
#endif
