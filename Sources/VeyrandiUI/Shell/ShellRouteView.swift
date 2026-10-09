#if os(iOS)
    import SwiftUI

    /// The page of a route. The `switch` has one branch for each page, so the compiler checks that every route has a
    /// page.
    struct ShellRouteView: View {
        let route: ShellRoute

        var body: some View {
            switch route {
            case .analytics(.askAI): AskAIPage()
            }
        }
    }
#endif
