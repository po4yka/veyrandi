#if os(iOS)
    import SwiftUI

    /// The Planning root. It shows the empty state until the Planning feature exists.
    struct PlanningRoot: View {
        var body: some View {
            RootEmptyState(destination: .planning)
                .rootChrome(for: .planning)
        }
    }
#endif
