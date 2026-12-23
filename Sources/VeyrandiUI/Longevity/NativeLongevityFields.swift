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
            country = profile?.country ?? locale.region?.identifier ?? ""
            birthYear = profile.map { String($0.birthYear) } ?? ""
            choice = profile?.choice ?? .combined
            source = profile?.source ?? .unitedNations
            basis = profile?.basis ?? .period
        }

        @MainActor
        func save(in session: NativeLongevitySession, now: Date) async -> NativeLongevityInvalid? {
            guard let year = Int(birthYear) else { return .birthYear }
            return await session.save(
                LongevityProfile(country: country, birthYear: year, choice: choice, source: source, basis: basis),
                now: now)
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

        private var countries: [(code: String, name: String)] {
            let text = Localizer(locale: locale)
            return Locale.Region.isoRegions.map(\.identifier).filter { $0.count == 2 && $0.allSatisfy(\.isLetter) }
                .map { (code: $0, name: text.country($0)) }
                .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        }

        private var choices: [LifeTableChoice] { session.model.choices(for: draft.country, source: draft.source) }

        private var sources: [LifeTableSource] { showsSources ? session.model.sources(for: draft.country) : [] }

        private var bases: [LifeTableBasis] {
            showsSources ? session.model.bases(for: draft.country, source: draft.source, choice: draft.choice) : []
        }

        var body: some View {
            Picker(selection: $draft.country) {
                ForEach(countries, id: \.code) { country in
                    Text(verbatim: country.name).tag(country.code)
                }
            } label: {
                Text.shell("Country of residence")
            }
            .pickerStyle(.navigationLink)
            .accessibilityIdentifier("native.longevity.country")
            LabeledContent {
                TextField(text: $draft.birthYear) { Text(verbatim: "") }
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
                    .monospacedDigit()
                    .accessibilityLabel(Text.shell("Birth year"))
                    .accessibilityIdentifier("native.longevity.birthYear")
            } label: {
                Text.shell("Birth year")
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

        private func message(_ invalid: NativeLongevityInvalid) -> Text {
            switch invalid {
            case .country: Text.shell("Select a country.")
            case .birthYear: Text.shell("Enter a birth year that gives an age from 0 to 110.")
            case .choice: Text.shell("Select a life table of this country.")
            }
        }
    }

    extension View {
        func longevityChoiceFollowsCountry(
            _ draft: Binding<NativeLongevityDraft>, session: NativeLongevitySession
        ) -> some View {
            onChange(of: [draft.wrappedValue.country, draft.wrappedValue.source.rawValue]) {
                draft.wrappedValue.follow(session.model)
            }
        }
    }
#endif
