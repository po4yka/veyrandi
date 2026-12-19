#if os(iOS)
    import SwiftUI

    struct NativePlanningStartHint: View {
        var body: some View {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text.shell("Budgets, goals, and subscriptions show here.")
                    Text.shell("To make one, open More.").foregroundStyle(Lumen.secondaryInk)
                }
                .padding(.vertical, 4)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.planning.start")
            }
        }
    }
#endif
