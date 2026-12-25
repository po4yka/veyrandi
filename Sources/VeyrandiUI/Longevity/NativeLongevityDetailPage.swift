#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeLongevityDetailPage: View {
        let session: NativeLongevitySession
        let shown: LongevityEstimate
        @Environment(\.locale) private var locale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate

        init(session: NativeLongevitySession, estimate: LongevityEstimate) {
            self.session = session
            shown = estimate
        }

        private var estimate: LongevityEstimate {
            session.estimate(on: session.financialDay(referenceDate)) ?? shown
        }

        private var year: IntegerFormatStyle<Int> { .number.grouping(.never).locale(locale) }

        var body: some View {
            let text = Localizer(locale: locale)
            LumenForm {
                Section {
                    row("Country of residence", text.country(estimate.table.country))
                    if let profile = session.model.profile {
                        row("Birth year", profile.birthYear.formatted(year))
                    }
                    row("Life table", text.tableChoice(estimate.table.choice))
                    row("Source", text.tableSource(estimate.table.source))
                    row("Mortality", text.tableBasis(estimate.table.basis))
                } header: {
                    Text.shell("Profile").foregroundStyle(Color.primary)
                }
                NativeLongevityAttribution(table: estimate.table, session: session)
                tableNotes
                riskFactors
                method
                if case .success = session.healthyYears(on: session.financialDay(referenceDate)) {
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
                if let years = estimate.table.projection?.years, let first = years.first, let last = years.last {
                    Text(verbatim: text("life.cohortTable \(first.formatted(year)) \(last.formatted(year))"))
                        .accessibilityIdentifier("native.longevity.cohort")
                } else {
                    Text(verbatim: text("life.periodTable \(estimate.table.referenceYear.formatted(year))"))
                }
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
        let table: LifeTable
        var session: NativeLongevitySession?
        @Environment(\.locale) private var locale

        private var terms: LifeTableTerms { table.terms }

        var body: some View {
            let text = Localizer(locale: locale)
            Section {
                Text(verbatim: terms.source).accessibilityIdentifier("native.longevity.attribution")
                LabeledContent {
                    Text(table.referenceYear, format: .number.grouping(.never)).monospacedDigit()
                } label: {
                    Text.shell("Reference year")
                }
                Group {
                    if let retrieved = table.retrieved {
                        Text(verbatim: text("life.retrieved \(text.day(retrieved))"))
                    } else {
                        Text.shell("Bundled with the app")
                    }
                }
                .accessibilityIdentifier("native.longevity.freshness")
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
                if let session, session.canCheck(table) {
                    Button {
                        Task { await session.checkForNewerTables() }
                    } label: {
                        Text.shell("Check for a newer table")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(session.check == .checking)
                    .accessibilityIdentifier("native.longevity.check")
                    if let check = session.check {
                        status(check).accessibilityIdentifier("native.longevity.checkResult")
                    }
                }
            } header: {
                Text.shell("Life table source").foregroundStyle(Color.primary)
            }
        }

        private func status(_ check: NativeLifeTableCheck) -> Text {
            switch check {
            case .checking: Text.shell("Checking…")
            case .updated: Text.shell("A newer table is now in use.")
            case .current: Text.shell("No newer table is available.")
            case .failed: Text.shell("The check failed. The current table stays in use.")
            }
        }
    }
#endif
