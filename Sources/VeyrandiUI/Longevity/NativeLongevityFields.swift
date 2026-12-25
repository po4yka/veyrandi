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
            guard let profile = profile(in: locale) else { return .birthYear }
            return await session.save(profile, now: now)
        }

        func profile(in locale: Locale) -> LongevityProfile? {
            year(in: locale).map {
                LongevityProfile(country: country, birthYear: $0, choice: choice, source: source, basis: basis)
            }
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

        var body: some View {
            NativeCountryCard(country: $draft.country, birthYear: $draft.birthYear)
            if draft.hasNoTable(in: session.model) { NativeNoTableNote() }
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
                Text.shell(invalid.message)
                    .foregroundStyle(Lumen.secondaryInk)
                    .accessibilityIdentifier("native.longevity.invalid")
            }
        }

    }

    extension NativeLongevityInvalid {
        var message: LocalizedStringKey {
            switch self {
            case .country: "Select a country."
            case .birthYear: "Enter a birth year that gives an age from 0 to 110."
            case .choice: "Select a life table of this country."
            }
        }
    }

    struct NativeNoTableNote: View {
        @Environment(\.locale) private var locale

        static func text(in locale: Locale) -> String { Localizer(locale: locale)("No estimate for this country.") }

        var body: some View {
            Text(verbatim: Self.text(in: locale)).foregroundStyle(Lumen.secondaryInk)
                .accessibilityIdentifier("native.longevity.noTable")
        }
    }

    private struct NativeLongevityCountryChange: ViewModifier {
        @Binding var draft: NativeLongevityDraft
        let session: NativeLongevitySession?
        @Environment(\.locale) private var locale

        func body(content: Content) -> some View {
            content
                .onChange(of: [draft.country, draft.source.rawValue]) {
                    if let session { draft.follow(session.model) }
                }
                .onChange(of: draft.country) {
                    guard let session, draft.hasNoTable(in: session.model) else { return }
                    var note = AttributedString(NativeNoTableNote.text(in: locale))
                    note.accessibilitySpeechAnnouncementPriority = .high
                    AccessibilityNotification.Announcement(note).post()
                }
        }
    }

    extension View {
        func longevityCountry(
            _ draft: Binding<NativeLongevityDraft>, session: NativeLongevitySession?
        ) -> some View {
            modifier(NativeLongevityCountryChange(draft: draft, session: session))
        }
    }
#endif
