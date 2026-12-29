#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeLongevityPage: View {
        let session: NativeLongevitySession
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @State private var draft: NativeLongevityDraft?
        @State private var invalid: NativeLongevityInvalid?
        @State private var deleting = false
        @State private var saving = false

        private var today: FinancialDate? { session.financialDay(referenceDate) }
        private var now: Date { session.instant(referenceDate) }
        private var profile: LongevityProfile? { session.model.profile }

        private var fields: Binding<NativeLongevityDraft> {
            Binding(
                get: { draft ?? NativeLongevityDraft(profile: profile, locale: locale) },
                set: {
                    if $0 != draft { invalid = nil }
                    draft = $0
                })
        }

        var body: some View {
            LumenForm {
                if session.model.storage == .unavailable {
                    NativeLongevityRetry(session: session)
                } else {
                    profileForm
                }
            }
            .longevityCountry(fields, session: session)
            .onChange(of: profile) {
                draft = nil; invalid = nil
            }
            .accessibilityIdentifier("native.longevity")
            .navigationTitle(Text.shell("Life-time estimate")).toolbarTitleDisplayMode(.inline)
            .settingsSheetClose()
            .task { await session.refresh(now: now) }
        }

        @ViewBuilder private var profileForm: some View {
            Group {
                if profile != nil {
                    NativeLongevityEstimateSection(session: session, today: today, now: now)
                }
                Section {
                    NativeLongevityFields(
                        draft: fields, session: session, invalid: invalid, showsSources: true)
                    Button {
                        saving = true
                        let submitted = fields.wrappedValue
                        Task {
                            defer { saving = false }
                            invalid = await submitted.save(in: session, now: now, locale: locale)
                            if invalid == nil, !session.model.saveFailed { draft = nil }
                        }
                    } label: {
                        Text.shell("Save")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(draft == nil && profile != nil)
                    .accessibilityIdentifier("native.longevity.save")
                } footer: {
                    Text.shell("life.storage")
                }
                if let table = session.model.averagePay, !fields.wrappedValue.country.isEmpty {
                    NativeAveragePaySection(pay: table.countries[fields.wrappedValue.country], today: today)
                }
                if profile != nil {
                    Section {
                        Button(role: .destructive) {
                            deleting = true
                        } label: {
                            Text.shell("Delete profile")
                        }
                        .buttonStyle(.actionCapsule)
                        .accessibilityIdentifier("native.longevity.delete")
                    }
                }
            }
            .disabled(saving)
            .confirmationDialog(
                Text.shell("Delete the life-time profile?"), isPresented: $deleting, titleVisibility: .visible
            ) {
                Button(role: .destructive) {
                    saving = true
                    Task {
                        defer { saving = false }
                        await session.delete()
                        if !session.model.saveFailed { draft = nil; invalid = nil }
                    }
                } label: {
                    Text.shell("Delete profile")
                }
                .accessibilityIdentifier("native.longevity.delete.confirm")
            } message: {
                Text.shell("This also removes the estimate, the day count, and each life-time share.")
            }
        }
    }

    struct NativeLongevityRetry: View {
        let session: NativeLongevitySession

        var body: some View {
            Section {
                if session.model.saveFailed {
                    Text.shell("The profile was not saved.").accessibilityIdentifier("native.longevity.saveFailed")
                } else {
                    Text.shell("Life tools could not be loaded.")
                }
                Button {
                    Task { await session.reload() }
                } label: {
                    Text.shell("Retry")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.longevity.retry")
            }
        }
    }

    struct NativeLongevityEstimateSection: View {
        let session: NativeLongevitySession
        let today: FinancialDate?
        let now: Date
        @Environment(\.locale) private var locale

        var body: some View {
            let text = Localizer(locale: locale)
            if let today, case .success(let estimate) = session.model.estimate(on: today) {
                Section {
                    if session.model.record.showsCount, let days = session.model.remainingDays(now: now),
                        let count = session.model.count
                    {
                        NativeLongevityCountLine(days: days, count: count)
                    }
                    LabeledContent {
                        Text(verbatim: text.years(estimate.medianYears)).monospacedDigit()
                    } label: {
                        Text.shell("Median")
                    }
                    .accessibilityIdentifier("native.longevity.median")
                    if !session.model.record.showsCount || session.model.count == nil {
                        LabeledContent {
                            Text(verbatim: text.yearRange(estimate)).monospacedDigit()
                        } label: {
                            Text.shell("Range")
                        }
                        .accessibilityIdentifier("native.longevity.range")
                    }
                    NavigationLink {
                        NativeLongevityDetailPage(session: session, estimate: estimate)
                    } label: {
                        Text.shell("Sources and method")
                    }
                    .accessibilityIdentifier("native.longevity.detail")
                } footer: {
                    Text(verbatim: text.estimateGroup(estimate) + " " + text("life.notForecast"))
                        .accessibilityIdentifier("native.longevity.group")
                }
                NativeHealthyYearsSection(session: session, today: today)
                NativeLifeTimeBaseSection(session: session, today: today, age: estimate.age)
                Section {
                    Toggle(
                        isOn: Binding(
                            get: { session.model.record.showsCount },
                            set: { value in Task { await session.setShowsCount(value) } })
                    ) {
                        Text.shell("Show day count in Personal facts")
                    }
                    .accessibilityIdentifier("native.longevity.showsCount")
                }
                if session.model.count != nil {
                    NativeLongevityOutputs(session: session)
                }
            } else if let today, case .failure(let gap) = session.model.estimate(on: today) {
                Section {
                    Group {
                        switch gap {
                        case .unsupportedCountry: Text.shell("No approved data covers this country.")
                        case .ageOutsideTable: Text.shell("The age is outside the life table.")
                        case .noProfile: EmptyView()
                        }
                    }
                    .accessibilityIdentifier("native.longevity.unavailable")
                }
            }
        }
    }

    struct NativeLongevityCountLine: View {
        let days: Int
        let count: NativeLongevityCount
        @Environment(\.locale) private var locale

        var body: some View {
            let text = Localizer(locale: locale)
            let figure = text.dayCount(days)
            let range = text.countRange(count)
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: figure.shown).font(Font.allo(.body, weight: .medium)).monospacedDigit()
                Text(verbatim: range).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: figure.spoken + ". " + range))
            .accessibilityIdentifier("native.longevity.count")
        }
    }

    struct NativeHealthyYearsSection: View {
        let session: NativeLongevitySession
        let today: FinancialDate?
        @Environment(\.locale) private var locale

        var body: some View {
            if let result = session.healthyYears(on: today) {
                Section {
                    switch result {
                    case .success(let healthy):
                        LabeledContent {
                            Text(verbatim: Localizer(locale: locale).years(Int(healthy.years.rounded())))
                                .monospacedDigit()
                        } label: {
                            Text.shell("Healthy years, on average")
                        }
                        .accessibilityIdentifier("native.longevity.healthy")
                    case .failure(let gap):
                        LabeledContent {
                            Group {
                                switch gap {
                                case .ageBelowSource: Text.shell("Not available: The source starts at age 16")
                                default: Text.shell("Not available: No approved data covers this country")
                                }
                            }
                        } label: {
                            Text.shell("Healthy years")
                        }
                        .accessibilityIdentifier("native.longevity.healthy.unavailable")
                    }
                } footer: {
                    if case .success = result { Text.shell("life.healthy.footer") }
                }
            }
        }
    }
#endif
