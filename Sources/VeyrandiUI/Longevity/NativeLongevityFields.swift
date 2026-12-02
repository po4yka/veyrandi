#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeLongevityDraft: Equatable {
        var country: String
        var birthYear: String
        var choice: LifeTableChoice

        init(profile: LongevityProfile?, locale: Locale) {
            country = profile?.country ?? locale.region?.identifier ?? ""
            birthYear = profile.map { String($0.birthYear) } ?? ""
            choice = profile?.choice ?? .combined
        }

        @MainActor
        func save(in session: NativeLongevitySession, now: Date) -> NativeLongevityInvalid? {
            guard let year = Int(birthYear) else { return .birthYear }
            return session.save(country: country, birthYear: year, choice: choice, now: now)
        }
    }

    struct NativeLongevityFields: View {
        @Binding var draft: NativeLongevityDraft
        let session: NativeLongevitySession
        let invalid: NativeLongevityInvalid?
        @Environment(\.locale) private var locale

        private var countries: [(code: String, name: String)] {
            let text = Localizer(locale: locale)
            return Locale.Region.isoRegions.map(\.identifier).filter { $0.count == 2 && $0.allSatisfy(\.isLetter) }
                .map { (code: $0, name: text.country($0)) }
                .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        }

        private var choices: [LifeTableChoice] { session.model.choices(for: draft.country) }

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
            if choices.count > 1 {
                Picker(selection: $draft.choice) {
                    ForEach(choices, id: \.self) { choice in
                        Text(verbatim: Localizer(locale: locale).tableChoice(choice)).tag(choice)
                    }
                } label: {
                    Text.shell("Life table")
                }
                .accessibilityIdentifier("native.longevity.choice")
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
            onChange(of: draft.wrappedValue.country) { _, country in
                let offered = session.model.choices(for: country)
                if let first = offered.last, !offered.contains(draft.wrappedValue.choice) {
                    draft.wrappedValue.choice = first
                }
            }
        }
    }
#endif
