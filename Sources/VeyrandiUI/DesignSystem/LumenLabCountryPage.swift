#if DEBUG
    #if os(iOS)
        import SwiftUI
        import VeyrandiApplication
        import VeyrandiPresentation

        private enum LumenLabSceneEnd: String, CaseIterable {
            case leaves = "Leaves"
            case stays = "Stays"
        }

        private enum LumenLabSceneColor: String, CaseIterable {
            case palette = "Palette"
            case local = "Local color"
        }

        private struct LumenLabArrival: Equatable {
            var country: String
            var end: LumenLabSceneEnd
            var count = 0
        }

        struct LumenLabCountryPage: View {
            private static let state = LumenLabLaunch.state.split(separator: "-").map(String.init)

            @State private var arrival = LumenLabArrival(
                country: state.first { $0.count == 2 } ?? "", end: state.contains("stays") ? .stays : .leaves)
            @State private var color: LumenLabSceneColor = state.contains("palette") ? .palette : .local
            @State private var year = "1990"

            var body: some View {
                LumenForm {
                    Section {
                        LumenLabCountryCard(arrival: arrival, color: color, country: $arrival.country, year: $year)
                            .listRowInsets(EdgeInsets())
                        LabeledContent {
                            Text(verbatim: arrival.country.isEmpty ? "—" : "United Nations")
                        } label: {
                            Text(verbatim: "Life time")
                        }
                        LabeledContent {
                            Text(verbatim: income)
                        } label: {
                            Text(verbatim: "Income")
                        }
                    }
                    Section {
                        Picker(selection: $arrival.end) {
                            ForEach(LumenLabSceneEnd.allCases, id: \.self) { Text(verbatim: $0.rawValue).tag($0) }
                        } label: {
                            Text(verbatim: "Scene after the motion")
                        }
                        .accessibilityIdentifier("lumenLab.country.end")
                        Picker(selection: $color) {
                            ForEach(LumenLabSceneColor.allCases, id: \.self) { Text(verbatim: $0.rawValue).tag($0) }
                        } label: {
                            Text(verbatim: "Color")
                        }
                        .accessibilityIdentifier("lumenLab.country.color")
                        Button {
                            arrival.count += 1
                        } label: {
                            Text(verbatim: "Replay")
                        }
                        .disabled(arrival.country.isEmpty)
                        .accessibilityIdentifier("lumenLab.country.replay")
                    } header: {
                        Text(verbatim: "Prototype")
                    }
                }
                .navigationTitle(Text(verbatim: "Life-time estimate"))
                .navigationBarTitleDisplayMode(.inline)
            }

            private var income: String {
                guard !arrival.country.isEmpty else { return "—" }
                let code = arrival.country == "GR" ? "EL" : arrival.country
                switch NativeStatisticalSource.allCases.first(where: { $0.geographies.contains(code) }) {
                case .geostat: return "Geostat, off"
                case .eurostat: return "Eurostat, off"
                case .worldBank: return "World Bank, off"
                case nil: return "Not available"
                }
            }
        }

        private struct LumenLabCountryCard: View {
            let arrival: LumenLabArrival
            let color: LumenLabSceneColor
            @Binding var country: String
            @Binding var year: String
            @State private var scene: LumenLabScene?
            @State private var raised = false
            @State private var travel = 0.0
            @State private var selecting = false
            @Environment(\.locale) private var locale
            @Environment(\.nativePalette) private var palette
            @Environment(\.accessibilityReduceMotion) private var reduceMotion
            @Environment(\.dynamicTypeSize) private var textSize

            private var still: Bool { reduceMotion || ProcessInfo.processInfo.isLowPowerModeEnabled }
            private var large: Bool { textSize.isAccessibilitySize }

            var body: some View {
                fields
                    .containerRelativeFrame(.horizontal, alignment: .leading) { width, _ in
                        large ? width - 2 * Lumen.pageMargin : width * 0.44
                    }
                    .frame(maxWidth: .infinity, minHeight: 148, alignment: .leading)
                    .background(alignment: .bottomTrailing) {
                        if let scene, !large {
                            LumenLabSceneView(
                                scene: scene, ink: LumenLabSceneInk(palette: palette, local: color == .local),
                                raised: raised, travel: travel, still: still
                            )
                            .id(scene)
                            .aspectRatio(LumenLabScene.size, contentMode: .fit)
                            .frame(height: 132)
                        }
                    }
                    .task(id: arrival) { await play() }
            }

            private var fields: some View {
                VStack(alignment: .leading, spacing: 12) {
                    Button {
                        selecting = true
                    } label: {
                        field("Country of residence") {
                            HStack(spacing: 4) {
                                Text(verbatim: name)
                                    .foregroundStyle(country.isEmpty ? Lumen.secondaryInk : Color.primary)
                                    .contentTransition(.opacity)
                                    .animation(Motion.fade, value: country)
                                Image(systemName: "chevron.forward").font(Font.allo(.footnote))
                                    .foregroundStyle(Lumen.secondaryInk).accessibilityHidden(true)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("lumenLab.country")
                    .sheet(isPresented: $selecting) {
                        NavigationStack { LumenLabCountryList(country: $country) }
                    }
                    field("Birth year") {
                        TextField(text: $year) { Text(verbatim: "Year") }
                            .keyboardType(.numberPad).monospacedDigit()
                            .accessibilityLabel(Text(verbatim: "Birth year"))
                    }
                }
                .padding(.vertical, 12)
                .padding(.leading, 16)
            }

            private var name: String {
                country.isEmpty ? "Select" : locale.localizedString(forRegionCode: country) ?? country
            }

            private func field(_ title: String, @ViewBuilder value: () -> some View) -> some View {
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: title).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                    value().font(Font.allo(.body))
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(.rect)
            }

            private func play() async {
                guard !country.isEmpty else { return }
                do {
                    raised = false
                    try await Task.sleep(for: Motion.medium)
                    scene = LumenLabScene(country: country)
                    travel = 0
                    try await Task.sleep(for: Motion.stagger)
                    raised = true
                    withAnimation(Motion.settle(Motion.lumenDuration * 2.4)) { travel = 1 }
                    guard arrival.end == .leaves else { return }
                    try await Task.sleep(for: Motion.lumenDuration * 2.4)
                    raised = false
                } catch { return }
            }
        }

        private struct LumenLabCountryList: View {
            @Binding var country: String
            @Environment(\.locale) private var locale
            @Environment(\.dismiss) private var dismiss
            @State private var query = ""

            private var countries: [(code: String, name: String)] {
                Locale.Region.isoRegions.map(\.identifier).filter { $0.count == 2 && $0.allSatisfy(\.isLetter) }
                    .map { (code: $0, name: locale.localizedString(forRegionCode: $0) ?? $0) }
                    .filter { query.isEmpty || $0.name.localizedStandardContains(query) }
                    .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            }

            var body: some View {
                LumenList {
                    if query.isEmpty, let region = locale.region?.identifier {
                        Section { row(region, locale.localizedString(forRegionCode: region) ?? region) }
                    }
                    Section {
                        ForEach(countries, id: \.code) { row($0.code, $0.name) }
                    }
                }
                .searchable(text: $query)
                .navigationTitle(Text(verbatim: "Country of residence"))
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) { dismiss() }
                    }
                }
                .navigationBarTitleDisplayMode(.inline)
            }

            private func row(_ code: String, _ name: String) -> some View {
                Button {
                    country = code
                    dismiss()
                } label: {
                    HStack {
                        Text(verbatim: name)
                        Spacer()
                        if country == code { Image(systemName: "checkmark") }
                    }
                }
                .foregroundStyle(Color.primary)
                .accessibilityAddTraits(country == code ? .isSelected : [])
                .accessibilityIdentifier("lumenLab.country.\(code)")
            }
        }
    #endif
#endif
