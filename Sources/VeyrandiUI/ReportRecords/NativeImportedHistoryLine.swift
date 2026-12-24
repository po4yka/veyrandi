#if os(iOS)
    import SwiftUI

    struct NativeImportedHistoryLine: View {
        var body: some View {
            Text.shell("Includes imported history")
                .font(Font.allo(.subheadline)).foregroundStyle(OverviewColors.secondaryLabel)
                .accessibilityIdentifier("native.analytics.withImportedHistory")
        }
    }
#endif
