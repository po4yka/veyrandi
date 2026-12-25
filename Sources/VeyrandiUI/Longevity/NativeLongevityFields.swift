#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeLongevityDraft: Equatable {
        var country: String
        var birthYear: String
        var choice: LifeTableChoice
        var source: LifeTableSource
        var basis: LifeTableBasis

        init(profile: LongevityProfile?, locale: Locale) {
            country = profile?.country ?? ""
            birthYear = profile?.birthYear.formatted(.number.grouping(.never).locale(locale)) ?? ""
            choice = profile?.choice ?? .combined
            source = profile?.source ?? .unitedNations
            basis = profile?.basis ?? .period
        }

        func year(in locale: Locale) -> Int? {
            NativeLocalizedDecimalInput.value(birthYear, maximumFractionDigits: 0, localeIdentifier: locale.identifier)
                .flatMap { Int($0.canonicalString) }
        }

        @MainActor
        func save(in session: NativeLongevitySession, now: Date, locale: Locale) async -> NativeLongevityInvalid? {
            guard !country.isEmpty else { return .country }
            guard let year = year(in: locale) else { return .birthYear }
            return await session.save(
                LongevityProfile(country: country, birthYear: year, choice: choice, source: source, basis: basis),
                now: now)
        }

        func hasNoTable(in model: NativeLongevityModel) -> Bool {
            !country.isEmpty && model.sources(for: country).isEmpty
        }

        mutating func follow(_ model: NativeLongevityModel) {
            let sources = model.sources(for: country)
            if !sources.isEmpty, !sources.contains(source) { source = .unitedNations }
            let offered = model.choices(for: country, source: source)
            if let last = offered.last, !offered.contains(choice) { choice = last }
            let bases = model.bases(for: country, source: source, choice: choice)
            if !bases.isEmpty, !bases.contains(basis) { basis = .period }
        }
    }

    struct NativeLongevityFields: View {
        @Binding var draft: NativeLongevityDraft
        let session: NativeLongevitySession
        let invalid: NativeLongevityInvalid?
        var showsSources = false
        @Environment(\.locale) private var locale

        private var choices: [LifeTableChoice] { session.model.choices(for: draft.country, source: draft.source) }

        private var sources: [LifeTableSource] { showsSources ? session.model.sources(for: draft.country) : [] }

        private var bases: [LifeTableBasis] {
            showsSources ? session.model.bases(for: draft.country, source: draft.source, choice: draft.choice) : []
        }

        private var noEstimate: String { Localizer(locale: locale)("No estimate for this country.") }

        var body: some View {
            NativeCountryCard(country: $draft.country, birthYear: $draft.birthYear)
                .onChange(of: draft.country) { announceNoTable() }
            if draft.hasNoTable(in: session.model) {
                Text(verbatim: noEstimate)
                    .foregroundStyle(Lumen.secondaryInk)
                    .accessibilityIdentifier("native.longevity.noTable")
            }
            if sources.count > 1 {
                LumenPicker(selection: $draft.source) {
                    ForEach(sources, id: \.self) { source in
                        Text(verbatim: Localizer(locale: locale).tableSource(source)).tag(source)
                    }
                } label: {
                    Text.shell("Source")
                }
                .accessibilityIdentifier("native.longevity.source")
            }
            if choices.count > 1 {
                LumenPicker(selection: $draft.choice) {
                    ForEach(choices, id: \.self) { choice in
                        Text(verbatim: Localizer(locale: locale).tableChoice(choice)).tag(choice)
                    }
                } label: {
                    Text.shell("Life table")
                }
                .accessibilityIdentifier("native.longevity.choice")
            }
            if bases.count > 1 {
                LumenPicker(selection: $draft.basis) {
                    ForEach(bases, id: \.self) { basis in
                        Text(verbatim: Localizer(locale: locale).tableBasis(basis)).tag(basis)
                    }
                } label: {
                    Text.shell("Mortality")
                }
                .accessibilityIdentifier("native.longevity.basis")
            }
            if let invalid {
                message(invalid)
                    .foregroundStyle(Lumen.secondaryInk)
                    .accessibilityIdentifier("native.longevity.invalid")
            }
        }

        private func announceNoTable() {
            guard draft.hasNoTable(in: session.model) else { return }
            var note = AttributedString(noEstimate)
            note.accessibilitySpeechAnnouncementPriority = .high
            AccessibilityNotification.Announcement(note).post()
        }

        private func message(_ invalid: NativeLongevityInvalid) -> Text {
            switch invalid {
            case .country: Text.shell("Select a country.")
            case .birthYear: Text.shell("Enter a birth year that gives an age from 0 to 110.")
            case .choice: Text.shell("Select a life table of this country.")
            }
        }
    }

    extension View {
        func longevityCountry(
            _ draft: Binding<NativeLongevityDraft>, session: NativeLongevitySession
        ) -> some View {
            onChange(of: [draft.wrappedValue.country, draft.wrappedValue.source.rawValue]) {
                draft.wrappedValue.follow(session.model)
            }
        }
    }
#endif
