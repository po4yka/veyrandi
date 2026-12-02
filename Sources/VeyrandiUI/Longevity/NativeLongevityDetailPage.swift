#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeLongevityDetailPage: View {
        let session: NativeLongevitySession
        let estimate: LongevityEstimate
        @Environment(\.locale) private var locale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate

        var body: some View {
            let text = Localizer(locale: locale)
            LumenForm {
                Section {
                    row("Country of residence", text.country(estimate.table.country))
                    if let profile = session.model.profile {
                        row("Birth year", String(profile.birthYear))
                    }
                    row("Life table", text.tableChoice(estimate.table.choice))
                } header: {
                    Text.shell("Profile").foregroundStyle(Color.primary)
                }
                NativeLongevityAttribution(terms: estimate.table.terms, year: estimate.table.referenceYear)
                tableNotes
                riskFactors
                method
                if case .success = session.healthyYears(on: NativeFinancialDay.current(referenceDate)) {
                    Section {
                        Text.shell("life.healthy.source").accessibilityIdentifier("native.longevity.healthy.source")
                    } header: {
                        Text.shell("Healthy years").foregroundStyle(Color.primary)
                    }
                }
            }
            .accessibilityIdentifier("native.longevity.detailPage")
            .navigationTitle(Text.shell("Sources and method")).toolbarTitleDisplayMode(.inline)
            .settingsSheetClose()
        }

        @ViewBuilder private var tableNotes: some View {
            let text = Localizer(locale: locale)
            Section {
                if estimate.table.isModelEstimate {
                    Text.shell("life.modelEstimate")
                        .accessibilityIdentifier("native.longevity.modelEstimate")
                }
                if let age = estimate.extensionAge {
                    Text(verbatim: text("life.extension \(age)"))
                        .accessibilityIdentifier("native.longevity.extension")
                }
                Text(verbatim: text("life.periodTable \(String(estimate.table.referenceYear))"))
            }
        }

        @ViewBuilder private var riskFactors: some View {
            let text = Localizer(locale: locale)
            Section {
                if estimate.models.isEmpty {
                    Text.shell("No risk factor is applied. No verified model covers this table.")
                }
                ForEach(estimate.models, id: \.self) { model in
                    Text(verbatim: model.citation)
                }
                if estimate.limitApplied {
                    Text.shell("The limit of 0.5 to 5 was applied to a risk multiplier.")
                }
                if let first = estimate.unadjustedAges.first {
                    Text(verbatim: text("life.unadjusted \(first)"))
                }
            } header: {
                Text.shell("Risk factors").foregroundStyle(Color.primary)
            }
        }

        @ViewBuilder private var method: some View {
            let text = Localizer(locale: locale)
            Section {
                Text.shell("life.method")
                Text(verbatim: text("life.notForecast"))
            } header: {
                Text.shell("Method").foregroundStyle(Color.primary)
            }
        }

        private func row(_ key: LocalizedStringKey, _ value: String) -> some View {
            LabeledContent {
                Text(verbatim: value).monospacedDigit()
            } label: {
                Text.shell(key)
            }
        }
    }

    struct NativeLongevityAttribution: View {
        let terms: LifeTableTerms
        let year: Int

        var body: some View {
            Section {
                Text(verbatim: terms.source).accessibilityIdentifier("native.longevity.attribution")
                LabeledContent {
                    Text(verbatim: String(year)).monospacedDigit()
                } label: {
                    Text.shell("Reference year")
                }
                if let url = URL(string: terms.termsURL) {
                    Link(destination: url) {
                        LabeledContent {
                            Text(verbatim: terms.terms)
                        } label: {
                            Text.shell("License")
                        }
                    }
                    .accessibilityIdentifier("native.longevity.terms")
                }
                Text.shell("life.adapted")
            } header: {
                Text.shell("Life table source").foregroundStyle(Color.primary)
            }
        }
    }
#endif
