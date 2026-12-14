#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    struct NativePersonalFactsHub: View {
        @Environment(\.nativeStatisticsSession) private var statistics
        @Environment(\.nativePurchases) private var purchases
        @Environment(\.nativeLongevity) private var longevity

        var body: some View {
            LumenForm {
                equivalents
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
                                    .foregroundStyle(Lumen.secondaryInk)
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
                                    .foregroundStyle(Lumen.secondaryInk)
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

        private var equivalents: some View {
            Section {
                NavigationLink {
                    NativePurchaseDecisionsPage()
                } label: {
                    Text.shell("Earning and saving equivalents")
                }
                .accessibilityIdentifier("native.personalFacts.equivalents")
                NavigationLink {
                    NativeLifeTimeRatePage()
                } label: {
                    Text.shell("Money and time")
                }
                .accessibilityIdentifier("native.personalFacts.timeRate")
                if let purchases {
                    NavigationLink {
                        NativeIndependencePage(session: purchases)
                    } label: {
                        Text.shell("Financial independence")
                    }
                    .accessibilityIdentifier("native.personalFacts.independence")
                }
                if let longevity {
                    NavigationLink {
                        NativeLongevityPage(session: longevity)
                    } label: {
                        Text.shell("Life-time estimate")
                    }
                    .accessibilityIdentifier("native.personalFacts.longevity")
                }
            }
        }
    }
#endif
