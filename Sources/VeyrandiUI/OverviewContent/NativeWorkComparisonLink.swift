#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The Planning entry of the work-time comparison of this space (owner decision 2026-10-16). It opens the same
    /// page as the Overview insight; the comparison uses the viewer's own jobs and pay.
    struct NativeWorkComparisonLink: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewContentSession) private var content

        var body: some View {
            if content != nil {
                Section {
                    NavigationLink(value: ledger.spaceID.overviewRoute(.workInsight)) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text.shell("Work-time comparison")
                            Text.shell("Uses your own jobs and pay").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .accessibilityIdentifier("native.planning.workComparison")
                }
            }
        }
    }
#endif
