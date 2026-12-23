#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCountryCard: View {
        let country: String
        @Binding var birthYear: String
        @Binding var selecting: Bool
        @State private var scene: NativeCountryScene?
        @State private var raised = false
        @State private var travel = 0.0
        @State private var changes = 0
        @State private var played = 0
        @FocusState private var typing: Bool
        @Environment(\.locale) private var locale
        @Environment(\.nativePalette) private var palette
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.dynamicTypeSize) private var textSize

        private static let visit = Motion.lumenDuration * 2.4

        private var still: Bool { reduceMotion || ProcessInfo.processInfo.isLowPowerModeEnabled }

        var body: some View {
            fields
                .frame(maxWidth: .infinity, minHeight: 148, alignment: .leading)
                .background(alignment: .bottomTrailing) {
                    if let scene, !textSize.isAccessibilitySize {
                        NativeCountrySceneView(
                            scene: scene, ink: NativeCountryInk(palette: palette), raised: raised, travel: travel,
                            still: still
                        )
                        .id(scene)
                        .aspectRatio(NativeCountryScene.size, contentMode: .fit)
                        .frame(height: NativeCountryScene.size.height)
                    }
                }
                .listRowInsets(EdgeInsets())
                .onChange(of: country) { changes += 1 }
                .task(id: changes) { await play() }
        }

        @ViewBuilder private var fields: some View {
            if textSize.isAccessibilitySize {
                column
            } else {
                column.containerRelativeFrame(.horizontal, alignment: .leading) { width, _ in width * 0.44 }
            }
        }

        private var column: some View {
            VStack(alignment: .leading, spacing: 12) {
                Button {
                    selecting = true
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        title("Country of residence")
                        HStack(spacing: 4) {
                            name.contentTransition(.opacity).animation(Motion.fade, value: country)
                            Image(systemName: "chevron.forward").font(Font.allo(.footnote))
                                .foregroundStyle(Lumen.secondaryInk).accessibilityHidden(true)
                        }
                        .font(Font.allo(.body))
                    }
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("native.longevity.country")
                VStack(alignment: .leading, spacing: 0) {
                    Button {
                        typing = true
                    } label: {
                        title("Birth year").padding(.bottom, 4)
                            .frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHidden(true)
                    TextField(text: $birthYear, prompt: Text.shell("Enter").foregroundStyle(Lumen.secondaryInk)) {
                        Text.shell("Birth year")
                    }
                    .focused($typing)
                    .font(Font.allo(.body))
                    .keyboardType(.numberPad)
                    .monospacedDigit()
                    .accessibilityLabel(Text.shell("Birth year"))
                    .accessibilityIdentifier("native.longevity.birthYear")
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 16)
        }

        private var name: Text {
            country.isEmpty
                ? Text.shell("Select").foregroundStyle(Lumen.secondaryInk)
                : Text(verbatim: Localizer(locale: locale).country(country))
        }

        private func title(_ key: LocalizedStringKey) -> some View {
            Text.shell(key).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
        }

        private func play() async {
            raised = false
            guard changes != played else { return }
            do {
                try await Task.sleep(for: Motion.medium)
                played = changes
                guard !country.isEmpty else { return }
                scene = NativeCountryScene(country: country)
                travel = 0
                try await Task.sleep(for: Motion.stagger)
                raised = true
                withAnimation(Motion.settle(Self.visit)) { travel = 1 }
                try await Task.sleep(for: Self.visit)
                raised = false
            } catch { raised = false }
        }
    }

    struct NativeCountryList: View {
        @Binding var country: String
        @Environment(\.locale) private var locale
        @Environment(\.dismiss) private var dismiss
        @State private var query = ""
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
                    .filter { $0.count == 2 && $0.allSatisfy(\.isLetter) }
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
