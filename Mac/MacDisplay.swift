import Observation
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiPresentation

@MainActor @Observable
final class MacDisplay {
    private(set) var appearance: NativeAppearanceSession?
    private(set) var interface: NativeInterfaceSession?
    private(set) var failed = false
    private var loading = false

    var scheme: ColorScheme? {
        switch appearance?.value.mode ?? .system {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }

    var tint: Color {
        Color(ShellTint.assetName(for: appearance?.value.palette ?? .slate), bundle: .presentation)
    }

    var mark: Color {
        Color(ShellTint.markAssetName(for: appearance?.value.palette ?? .slate), bundle: .presentation)
    }

    func load(_ root: URL) async {
        guard !loading else { return }
        loading = true
        defer { loading = false }
        failed = false
        do {
            let stores = try await Self.stores(root)
            let colors = NativeAppearanceSession(store: stores.0)
            let formats = NativeInterfaceSession(store: stores.1)
            await colors.load()
            await formats.load()
            appearance = colors
            interface = formats
        } catch { failed = true }
    }

    @concurrent private static func stores(_ root: URL) async throws -> (
        SwiftDataAppearanceStore, SwiftDataInterfaceStore
    ) {
        try (
            SwiftDataAppearanceStore(storeURL: root.appending(path: "appearance.sqlite")),
            SwiftDataInterfaceStore(storeURL: root.appending(path: "interface.sqlite"))
        )
    }
}

extension EnvironmentValues {
    @Entry var macPalette: NativePalette = .slate
}

private struct MacToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Toggle(configuration).macSolidTint()
    }
}

private struct MacSolidTint: ViewModifier {
    @Environment(\.macPalette) private var palette

    func body(content: Content) -> some View {
        content.tint(Color(ShellTint.solidAssetName(for: palette), bundle: .presentation))
    }
}

extension View {
    func macSolidTint() -> some View { modifier(MacSolidTint()) }

    func macPrimaryAction() -> some View { buttonStyle(.borderedProminent).macSolidTint() }

    func macFormBar(@ViewBuilder _ bar: () -> some View) -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 0) {
                Divider()
                bar().padding()
            }.background(Lumen.page)
        }
    }
}

struct MacDisplayStyle: ViewModifier {
    let display: MacDisplay
    @Environment(\.locale) private var system

    func body(content: Content) -> some View {
        let locale = display.interface?.value?.displayLocale(overriding: system) ?? system.withFinancialMonths
        content
            .environment(\.locale, locale)
            .environment(\.calendar, locale.calendar)
            .environment(\.macPalette, display.appearance?.value.palette ?? .slate)
            .toggleStyle(MacToggleStyle())
            .environment(\.layoutDirection, LayoutDirection(of: locale))
            .tint(display.tint)
            .preferredColorScheme(display.scheme)
    }
}

struct MacDisplaySettings: View {
    let ledger: MacLedger
    let close: () -> Void
    @Environment(\.locale) private var locale
    private var display: MacDisplay { ledger.display }

    var body: some View {
        VStack {
            Form {
                if let session = display.appearance {
                    appearance(session)
                }
                if let session = display.interface {
                    interface(session)
                }
                if display.failed, let root = ledger.store?.root {
                    Text("Could not open settings.")
                    Button("Retry") { Task { await display.load(root) } }
                } else if display.appearance == nil {
                    ProgressView()
                }
            }.formStyle(.grouped).scrollContentBackground(.hidden)
            HStack {
                Spacer()
                Button("Done", action: close).keyboardShortcut(.cancelAction)
            }.padding()
        }
    }

    private func appearance(_ session: NativeAppearanceSession) -> some View {
        Section("Display and effects") {
            Group {
                Picker(
                    "Theme",
                    selection: Binding(
                        get: { session.value.mode },
                        set: { mode in Task { await session.apply(mode: mode, palette: session.value.palette) } })
                ) {
                    Text("System setting").tag(NativeAppearanceMode.system)
                    Text("Light").tag(NativeAppearanceMode.light)
                    Text("Dark").tag(NativeAppearanceMode.dark)
                }.accessibilityIdentifier("macTheme")
                Picker(
                    "Color palette",
                    selection: Binding(
                        get: { session.value.palette },
                        set: { palette in Task { await session.apply(mode: session.value.mode, palette: palette) } })
                ) {
                    Text("Slate").tag(NativePalette.slate)
                    Text("Sage").tag(NativePalette.sage)
                    Text("Stone").tag(NativePalette.stone)
                    Text("Graphite").tag(NativePalette.graphite)
                }.accessibilityIdentifier("macPalette")
            }.disabled(!session.hasLoaded || session.isSaving || session.isLoading)
            if session.failed {
                Text(
                    session.hasLoaded
                        ? LocalizedStringKey("Appearance could not be saved. Try again.")
                        : "Appearance could not be opened.")
                Button("Retry") { Task { await session.retry() } }
            }
        }
    }

    private func interface(_ session: NativeInterfaceSession) -> some View {
        Section("Language and region") {
            if let value = session.value {
                Group {
                    Picker(
                        "Interface language",
                        selection: Binding(
                            get: { value.language },
                            set: { language in
                                Task { await session.apply(language: language, regionCode: value.regionCode) }
                            })
                    ) {
                        Text("System setting").tag(AppLanguage?.none)
                        ForEach(AppLanguage.available(in: Bundle.main.localizations), id: \.self) { language in
                            Text(verbatim: language.nativeName).tag(Optional(language))
                        }
                    }.accessibilityIdentifier("macLanguage")
                    region(session, value)
                    Picker(
                        "Week starts on",
                        selection: Binding(
                            get: { value.weekStart },
                            set: { start in
                                Task {
                                    await session.apply(
                                        language: value.language, regionCode: value.regionCode, weekStart: start)
                                }
                            })
                    ) {
                        Text("System setting").tag(NativeWeekStart.system)
                        Text("Monday").tag(NativeWeekStart.monday)
                        Text("Sunday").tag(NativeWeekStart.sunday)
                    }.accessibilityIdentifier("macWeekStart")
                }.disabled(session.isSaving || session.isLoading)
            }
            if session.failed {
                Text("Could not open or save language and region settings.")
                Button("Retry") { Task { await session.retry() } }
            }
        }
    }

    private func region(_ session: NativeInterfaceSession, _ value: NativeInterfacePreferences) -> some View {
        Picker(
            "Region",
            selection: Binding(
                get: { value.regionCode },
                set: { region in Task { await session.apply(language: value.language, regionCode: region) }
                })
        ) {
            Text("System setting").tag(String?.none)
            ForEach(regions, id: \.code) { item in
                Text(verbatim: item.name).tag(Optional(item.code))
            }
        }.accessibilityIdentifier("macRegion")
    }

    private var regions: [(code: String, name: String)] {
        NativeInterfacePreferences.supportedRegionCodes.map {
            (code: $0, name: locale.localizedString(forRegionCode: $0) ?? $0)
        }.sorted { $0.name.compare($1.name, locale: locale) == .orderedAscending }
    }
}
