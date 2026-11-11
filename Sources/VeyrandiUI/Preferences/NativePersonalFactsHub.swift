#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    /// Personal facts, opened from Settings › Privacy only (owner decision 2026-11-08). The comparisons read only the
    /// statistics sources that the person turned on (owner decision 2026-11-11); the private inputs stay here.
    struct NativePersonalFactsHub: View {
        @Environment(\.nativeStatisticsSession) private var statistics

        var body: some View {
            Form {
                Section {
                    NavigationLink {
                        NativePurchaseDecisionsPage()
                    } label: {
                        Text.shell("Earning and saving equivalents")
                    }
                    .accessibilityIdentifier("native.personalFacts.equivalents")
                }
                if let statistics {
                    Section {
                        NavigationLink {
                            NativeIncomeComparisonPage()
                        } label: {
                            Text.shell("Income comparison")
                        }
                        .accessibilityIdentifier("native.personalFacts.income")
                        NavigationLink {
                            NativeRetainedFactsPage()
                        } label: {
                            LabeledContent {
                                Text(verbatim: String(statistics.value?.facts.count ?? 0)).monospacedDigit()
                            } label: {
                                Text.shell("Saved facts")
                            }
                        }
                        .accessibilityIdentifier("native.personalFacts.saved")
                        NavigationLink {
                            NativeStatisticalSourcesPage()
                        } label: {
                            LabeledContent {
                                Text(verbatim: String(statistics.value?.sources.count ?? 0)).monospacedDigit()
                            } label: {
                                Text.shell("Sources")
                            }
                        }
                        .accessibilityIdentifier("native.personalFacts.sources")
                    }
                }
            }
            .accessibilityIdentifier("native.personalFacts")
            .navigationTitle(Text.shell("Personal facts")).toolbarTitleDisplayMode(.inline)
            .settingsSheetClose()
        }
    }
#endif
