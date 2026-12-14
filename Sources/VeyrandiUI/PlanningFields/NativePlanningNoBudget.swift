#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct NativePlanningNoBudget: View {
        var body: some View {
            VStack(alignment: .leading, spacing: 4) {
                Text.shell("No budget yet").font(.headline).accessibilityIdentifier("shell.empty.planning")
                Text.shell("A budget shows what is left to spend in each period.").foregroundStyle(Lumen.secondaryInk)
            }
        }
    }
#endif
