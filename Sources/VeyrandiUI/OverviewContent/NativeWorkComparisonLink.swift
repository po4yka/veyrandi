#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeWorkComparisonLink: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewContentSession) private var content

        var body: some View {
            if content != nil {
                Section {
                    NavigationLink(value: ledger.spaceID.overviewRoute(.workInsight)) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text.shell("Work-time comparison")
                            Text.shell("Uses your own jobs and pay").font(.caption).foregroundStyle(Lumen.secondaryInk)
                        }
                    }
                    .accessibilityIdentifier("native.planning.workComparison")
                }
            }
        }
    }
#endif
