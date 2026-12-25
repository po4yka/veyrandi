#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCountryCard: View {
        @Binding var country: String
        @Binding var birthYear: String
        let note: LocalizedStringKey?
        @State private var staged: String?
        @State private var raised = false
        @State private var travel = 0.0
        @State private var shown: String?
        @FocusState private var typing: Bool
        @ScaledMetric(relativeTo: .body) private var line = LumenThreadPaint.line
        @Environment(\.locale) private var locale
        @Environment(\.nativePalette) private var palette
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.horizontalSizeClass) private var widthClass

        private static let sky = 48.0
        private static let visit = Motion.lumenDuration * 2.4

        private var sceneSize: CGSize {
            let scale = widthClass == .regular ? 1.4 : 1
            return CGSize(width: NativeCountryScene.size.width * scale, height: NativeCountryScene.size.height * scale)
        }

        private var ink: NativeCountryInk {
            let thread = LumenThreadPaint(
                tint: Lumen.tint(palette), dark: colorScheme == .dark, plain: contrast == .increased, line: line)
            return NativeCountryInk(
                palette: palette, dark: thread.dark,
                line: thread.weight() * NativeCountryScene.size.height / sceneSize.height)
        }

        private var still: Bool { reduceMotion || ProcessInfo.processInfo.isLowPowerModeEnabled }

        var body: some View {
            column
                .frame(
                    maxWidth: .infinity, minHeight: textSize.isAccessibilitySize ? nil : sceneSize.height + 16,
                    alignment: .leading
                )
                .background(alignment: .bottomTrailing) {
                    if let staged, !textSize.isAccessibilitySize {
                        NativeCountrySceneView(
                            scene: .of(staged), ink: ink, raised: raised, travel: travel, still: still
                        )
                        .id(staged)
                        .frame(width: sceneSize.width, height: sceneSize.height)
                    }
                }
                .listRowInsets([.vertical, .trailing], 0)
                .task(id: country) { await play() }
        }

        private var column: some View {
            VStack(alignment: .leading, spacing: 12) {
                NavigationLink {
                    NativeCountryList(country: $country)
                } label: {
                    besideScene {
                        VStack(alignment: .leading, spacing: 4) {
                            title("Country of residence")
                            HStack(alignment: .lastTextBaseline, spacing: 4) {
                                name.contentTransition(.opacity).animation(Motion.fade, value: country)
                                Image(systemName: "chevron.forward").font(Font.allo(.footnote))
                                    .foregroundStyle(Lumen.secondaryInk).accessibilityHidden(true)
                            }
                            .font(Font.allo(.body))
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .navigationLinkIndicatorVisibility(.hidden)
                .accessibilityValue(note.map { Text.shell($0) } ?? Text(verbatim: ""))
                .accessibilityIdentifier("native.longevity.country")
                VStack(alignment: .leading, spacing: 0) {
                    title("Birth year").padding(.bottom, 4).accessibilityHidden(true)
                    TextField(text: $birthYear, prompt: Text(verbatim: "—").foregroundStyle(Lumen.secondaryInk)) {
                        Text.shell("Birth year")
                    }
                    .focused($typing)
                    .font(Font.allo(.body))
                    .fieldKeyboard(.numberPad)
                    .monospacedDigit()
                    .accessibilityLabel(Text.shell("Birth year"))
                    .accessibilityIdentifier("native.longevity.birthYear")
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .background(alignment: .top) { birthYearArea }
            }
            .padding(.vertical, 12)
        }

        private var birthYearArea: some View {
            Button {
                typing = true
            } label: {
                Color.clear.frame(height: sceneSize.height).contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHidden(true)
        }

        @ViewBuilder private func besideScene(@ViewBuilder _ text: () -> some View) -> some View {
            if textSize.isAccessibilitySize {
                text()
            } else {
                text().containerRelativeFrame(.horizontal, alignment: .leading) { width, _ in
                    width - sceneSize.width + Self.sky - 16
                }
            }
        }

        private var name: some View {
            let text = Localizer(locale: locale)
            return LumenWords(verbatim: country.isEmpty ? text("Select") : text.country(country), smallest: .xSmall)
                .lineLimit(textSize.isAccessibilitySize ? nil : 3)
                .minimumScaleFactor(0.7)
                .foregroundStyle(country.isEmpty ? Lumen.secondaryInk : Color.primary)
        }

        private func title(_ key: LocalizedStringKey) -> some View {
            Text.shell(key).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
        }

        private func play() async {
            guard shown != country || !raised else { return }
            let next = country.isEmpty ? nil : country
            guard shown != nil else {
                staged = next; travel = 1; raised = true; shown = country
                return
            }
            raised = false
            do {
                try await Task.sleep(for: Motion.medium)
                staged = next; travel = 0
                try await Task.sleep(for: Motion.stagger)
                shown = country; raised = true
                withAnimation(Motion.settle(Self.visit)) { travel = 1 }
            } catch {}
        }
    }

    struct NativeCountryList: View {
        @Binding var country: String
        @Environment(\.locale) private var locale
        @Environment(\.dismiss) private var dismiss
        @State private var query = ""
        private static let unions: Set = ["EU", "EZ", "QO", "UN"]
        @State private var countries: [(code: String, name: String)] = []

        private var shown: [(code: String, name: String)] {
            let query = query.trimmingCharacters(in: .whitespaces)
            return query.isEmpty ? countries : countries.filter { $0.name.containsInSearch(query) }
        }

        var body: some View {
            LumenList {
                if query.isEmpty, let region = countries.first(where: { $0.code == locale.region?.identifier }) {
                    Section { row(region.code, region.name) }
                }
                Section {
                    ForEach(shown, id: \.code) { row($0.code, $0.name) }
                }
            }
            .searchable(text: $query)
            .navigationTitle(Text.shell("Country of residence")).toolbarTitleDisplayMode(.inline)
            .accessibilityIdentifier("native.longevity.countries")
            .task(id: locale) {
                let text = Localizer(locale: locale)
                countries = Locale.Region.isoRegions.map(\.identifier)
                    .filter { $0.count == 2 && $0.allSatisfy(\.isLetter) && !Self.unions.contains($0) }
                    .map { (code: $0, name: text.country($0)) }
                    .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            }
        }

        private func row(_ code: String, _ name: String) -> some View {
            Button {
                country = code
                dismiss()
            } label: {
                HStack {
                    Text(verbatim: name)
                    Spacer()
                    if country == code { Image(systemName: "checkmark").accessibilityHidden(true) }
                }
            }
            .foregroundStyle(Color.primary)
            .accessibilityAddTraits(country == code ? .isSelected : [])
            .accessibilityIdentifier("native.longevity.country.\(code)")
        }
    }
#endif
