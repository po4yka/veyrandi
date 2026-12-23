#if os(iOS)
    public import SwiftUI
    import VeyrandiApplication

    public struct NativeInterfaceSettings: View {
        @Environment(\.nativeInterfaceSession) private var session
        @Environment(\.locale) private var locale
        private let commonRegions = ["US", "DE", "RU", "GE"]

        public init() {}

        public var body: some View {
            if let session {
                Section {
                    if let value = session.value {
                        languagePicker(session, value: value)
                        regionPicker(session, value: value)
                        weekStartPicker(session, value: value)
                    }
                    if session.isLoading || session.isSaving { ProgressView() }
                    if session.failed {
                        Text.shell(
                            session.hasLoaded
                                ? "Interface settings could not be saved. Try again."
                                : "Interface settings could not be opened."
                        )
                        .accessibilityIdentifier("native.settings.interfaceFailure")
                        Button {
                            Task { await session.retry() }
                        } label: {
                            Text.shell("Retry")
                        }
                        .buttonStyle(.actionCapsule)
                        .disabled(session.isLoading || session.isSaving)
                    }
                } footer: {
                    Text.shell("Example: \(example)").accessibilityIdentifier("native.settings.interfaceExample")
                }
            }
        }

        private func languagePicker(_ session: NativeInterfaceSession, value: NativeInterfacePreferences) -> some View {
            LumenPicker(
                selection: Binding(
                    get: { session.value?.language ?? value.language },
                    set: { language in
                        Task { await session.apply(language: language, regionCode: session.value?.regionCode) }
                    }
                )
            ) {
                Text.shell("System setting").tag(NativeInterfaceLanguage.system)
                Text(verbatim: "English").tag(NativeInterfaceLanguage.english)
                Text(verbatim: "Русский").tag(NativeInterfaceLanguage.russian)
            } label: {
                Text.shell("Interface language")
            }
            .pickerStyle(.menu)
            .disabled(session.isLoading || session.isSaving)
            .accessibilityIdentifier("native.settings.language")
            .accessibilityValue(languageName(value.language))
            .id("native.settings.language")
        }

        private func regionPicker(_ session: NativeInterfaceSession, value: NativeInterfacePreferences) -> some View {
            LumenPicker(
                selection: Binding<String?>(
                    get: { session.value?.regionCode },
                    set: { region in Task { await session.apply(language: value.language, regionCode: region) } }
                )
            ) {
                Text.shell("System setting").tag(Optional<String>.none)
                Section {
                    regionRows(commonRegions)
                } header: {
                    Text.shell("Common regions")
                }
                Section {
                    regionRows(
                        NativeInterfacePreferences.supportedRegionCodes.filter { !commonRegions.contains($0) }.sorted {
                            regionName($0).localizedStandardCompare(regionName($1)) == .orderedAscending
                        })
                } header: {
                    Text.shell("All regions")
                }
            } label: {
                Text.shell("Region")
            }
            .pickerStyle(.menu)
            .disabled(session.isLoading || session.isSaving)
            .accessibilityIdentifier("native.settings.region")
            .accessibilityValue(value.regionCode.map { Text(verbatim: regionName($0)) } ?? Text.shell("System setting"))
            .id("native.settings.region")
        }

        private func weekStartPicker(
            _ session: NativeInterfaceSession, value: NativeInterfacePreferences
        ) -> some View {
            LumenPicker(
                selection: Binding(
                    get: { session.value?.weekStart ?? value.weekStart },
                    set: { start in
                        Task {
                            await session.apply(
                                language: value.language, regionCode: value.regionCode, weekStart: start)
                        }
                    }
                )
            ) {
                Text.shell("System setting").tag(NativeWeekStart.system)
                Text.shell("Monday").tag(NativeWeekStart.monday)
                Text.shell("Sunday").tag(NativeWeekStart.sunday)
            } label: {
                Text.shell("Week starts on")
            }
            .pickerStyle(.menu)
            .disabled(session.isLoading || session.isSaving)
            .accessibilityIdentifier("native.settings.weekStart")
            .accessibilityValue(weekStartName(value.weekStart))
        }

        private func regionRows(_ codes: [String]) -> some View {
            ForEach(codes, id: \.self) { code in
                Text(verbatim: regionName(code)).tag(Optional(code))
                    .accessibilityIdentifier("native.settings.region.\(code)")
            }
        }

        private var example: String {
            let sample = Date(timeIntervalSinceReferenceDate: 820_411_200)
            let style = Date.FormatStyle(date: .complete, time: .omitted, locale: locale, timeZone: .gmt)
            let day = sample.formatted(style)
            return day + " · " + 1234.5.formatted(.number.precision(.fractionLength(2)).locale(locale))
        }

        private func regionName(_ code: String) -> String { locale.localizedString(forRegionCode: code) ?? code }

        private func weekStartName(_ value: NativeWeekStart) -> Text {
            switch value {
            case .system: Text.shell("System setting")
            case .monday: Text.shell("Monday")
            case .sunday: Text.shell("Sunday")
            }
        }

        private func languageName(_ value: NativeInterfaceLanguage) -> Text {
            switch value {
            case .system: Text.shell("System setting")
            case .english: Text(verbatim: "English")
            case .russian: Text(verbatim: "Русский")
            }
        }
    }
#endif
