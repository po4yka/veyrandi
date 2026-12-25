#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePersonalFactsHub: View {
        @Environment(\.nativeStatisticsSession) private var statistics
        @Environment(\.nativePurchases) private var purchases
        @Environment(\.nativeLongevity) private var longevity
        @Environment(\.nativeLifeTime) private var lifeTime
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(NativeLedgerSession.self) private var ledger: NativeLedgerSession?

        private var text: Localizer { Localizer(locale: locale) }

        private var estimate: LongevityEstimate? {
            guard let longevity, longevity.model.record.showsCount,
                let today = longevity.financialDay(referenceDate),
                case .success(let estimate) = longevity.model.estimate(on: today)
            else { return nil }
            return estimate
        }

        private var freeYears: Double? {
            guard let inputs = purchases?.book.settings.independence,
                case .success(let scenario) = IndependenceEngine.scenario(inputs.scenario)
            else { return nil }
            return scenario.years
        }

        private var hour: Money? {
            guard let day = ledger?.financialDay(referenceDate) else { return nil }
            return lifeTime?.rate(on: day)?.shownMoney(forHours: .one)
        }

        var body: some View {
            LumenForm {
                if !textSize.isAccessibilitySize { lifeLine }
                equivalents
                if textSize.isAccessibilitySize { lifeLine }
                if let statistics {
                    Section {
                        NavigationLink {
                            NativeIncomeComparisonPage()
                        } label: {
                            NativeSettingsLinkLabel(title: "Income comparison", symbol: "chart.bar") {}
                        }
                        .accessibilityIdentifier("native.personalFacts.income")
                        NavigationLink {
                            NativeRetainedFactsPage()
                        } label: {
                            NativeSettingsLinkLabel(title: "Saved facts", symbol: "bookmark") {
                                if let value = statistics.value { Text(value.facts.count, format: .number) }
                            }
                        }
                        .accessibilityIdentifier("native.personalFacts.saved")
                        NavigationLink {
                            NativeStatisticalSourcesPage()
                        } label: {
                            NativeSettingsLinkLabel(title: "Sources", symbol: "building.columns") {
                                if let value = statistics.value { Text(value.sources.count, format: .number) }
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

        @ViewBuilder private var lifeLine: some View {
            if let estimate {
                Section {
                    NativeLifeLine(
                        scale: .init(
                            age: estimate.age, low: estimate.lowYears, median: estimate.medianYears,
                            high: estimate.highYears, independence: hidden ? nil : freeYears))
                } footer: {
                    Text(verbatim: text.estimateGroup(estimate) + " " + text("life.notForecast"))
                }
            }
        }

        private var hiddenValue: some View {
            Text(verbatim: "••••").accessibilityLabel(Text.shell("Amounts are hidden"))
        }

        private var equivalents: some View {
            Section {
                NavigationLink {
                    NativePurchaseDecisionsPage()
                } label: {
                    NativeSettingsLinkLabel(title: "Earning and saving equivalents", symbol: "arrow.left.arrow.right") {
                    }
                }
                .accessibilityIdentifier("native.personalFacts.equivalents")
                NavigationLink {
                    NativeLifeTimeRatePage()
                } label: {
                    NativeSettingsLinkLabel(title: "Money and time", symbol: "clock") {
                        if let hour {
                            if hidden { hiddenValue } else { Text(verbatim: text("\(text.money(hour)) an hour")) }
                        }
                    }
                }
                .accessibilityIdentifier("native.personalFacts.timeRate")
                if let purchases {
                    NavigationLink {
                        NativeIndependencePage(session: purchases)
                    } label: {
                        NativeSettingsLinkLabel(title: "Financial independence", symbol: "flag") {
                            if let freeYears {
                                if hidden { hiddenValue } else { Text(verbatim: text.scenarioYears(freeYears)) }
                            }
                        }
                    }
                    .accessibilityIdentifier("native.personalFacts.independence")
                }
                if let longevity {
                    NavigationLink {
                        NativeLongevityPage(session: longevity)
                    } label: {
                        NativeSettingsLinkLabel(title: "Life-time estimate", symbol: "calendar") {
                            if let estimate { Text(verbatim: text.yearRange(estimate)) }
                        }
                    }
                    .accessibilityIdentifier("native.personalFacts.longevity")
                }
            }
        }
    }
#endif
