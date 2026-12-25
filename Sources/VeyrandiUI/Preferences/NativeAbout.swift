import Foundation
import VeyrandiPresentation

enum NativeOpenSourceLicense: String, CaseIterable, Identifiable {
    case allo, lucide, thinkingOrbs

    var id: String { rawValue }

    var name: String {
        switch self {
        case .allo: "Allo"
        case .lucide: "Lucide"
        case .thinkingOrbs: "Thinking Orbs"
        }
    }

    private var resource: String {
        switch self {
        case .allo: "OFL"
        case .lucide: "Lucide-LICENSE"
        case .thinkingOrbs: "ThinkingOrbs-LICENSE"
        }
    }

    var text: String? {
        let url =
            Bundle.module.url(forResource: resource, withExtension: "txt")
            ?? Bundle.presentation.url(forResource: resource, withExtension: "txt")
            ?? Bundle.presentation.url(forResource: resource, withExtension: "txt", subdirectory: "Fonts")
        guard let url else { return nil }
        do {
            return try String(contentsOf: url, encoding: .utf8)
        } catch {
            return nil
        }
    }
}

#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeAboutSettings: View {
        @Environment(\.nativeLongevity) private var longevity
        @Environment(\.locale) private var locale

        var body: some View {
            Section {
                LabeledContent {
                    Text(verbatim: version).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Version")
                }
                .accessibilityIdentifier("native.settings.about.version")
                NavigationLink {
                    NativePrivacyPolicy()
                } label: {
                    Text.shell("Privacy policy")
                }
                .accessibilityIdentifier("native.settings.about.privacyPolicy")
            }
            Section {
                ForEach(NativeOpenSourceLicense.allCases) { license in
                    NavigationLink {
                        NativeLicenseText(license: license)
                    } label: {
                        Text(verbatim: license.name)
                    }
                    .accessibilityIdentifier("native.settings.about.license.\(license.rawValue)")
                }
                if let tables = longevity?.model.tables {
                    NavigationLink {
                        LumenForm {
                            ForEach(tables.releases, id: \.source) { NativeLongevityAttribution(table: $0) }
                        }
                        .navigationTitle(Text.shell("Life table data")).toolbarTitleDisplayMode(.inline)
                        .settingsSheetClose()
                    } label: {
                        Text.shell("Life table data")
                    }
                    .accessibilityIdentifier("native.settings.about.lifeTables")
                    NativeAttributionLink(
                        title: "Time-use data", text: Text.shell("life.timeUse.attribution"),
                        identifier: "native.settings.about.timeUse")
                }
                if let read = longevity?.model.averagePay?.read {
                    NativeAttributionLink(
                        title: "Average pay data",
                        text: Text.shell("life.averagePay.attribution \(Localizer(locale: locale).day(read))"),
                        identifier: "native.settings.about.averagePay")
                }
            } header: {
                Text.shell("Licenses").foregroundStyle(Color.primary)
            }
        }

        private var version: String {
            let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String
            return [NativeReleaseNotes.currentVersion, build.map { "(\($0))" }].compactMap { $0 }.joined(separator: " ")
        }
    }

    private struct NativeAttributionLink: View {
        let title: LocalizedStringKey
        let text: Text
        let identifier: String

        var body: some View {
            NavigationLink {
                LumenForm {
                    Section { text.accessibilityIdentifier("\(identifier).text") }
                }
                .navigationTitle(Text.shell(title)).toolbarTitleDisplayMode(.inline)
                .settingsSheetClose()
            } label: {
                Text.shell(title)
            }
            .accessibilityIdentifier(identifier)
        }
    }

    private struct NativePrivacyPolicy: View {
        private static let sections: [(LocalizedStringKey, [LocalizedStringKey])] = [
            (
                "No account and no server",
                ["Veyrandi has no account and no server of its own.", "Your records stay on your devices."]
            ),
            (
                "iCloud sync",
                [
                    "Sync is off until you turn it on.",
                    "Your financial data is encrypted on the device before it goes to your private iCloud database.",
                    "Only your devices, your recovery kit, and the members of a shared space can open it.",
                ]
            ),
            ("Shared spaces", ["Members of a shared space see only that space.", "Your other spaces stay private."]),
            (
                "AI analysis",
                [
                    "Analysis on this device sends nothing.",
                    "Cloud requests from Ask AI and AI-assisted entry send data to the provider that you choose.",
                    "While “Review the data to send” is on, you see the data before each request.",
                ]
            ),
            (
                "Exchange rates and statistics",
                ["A source that you turn on downloads public data.", "The request contains no records."]
            ),
            ("Places", ["When you add a place, Apple Maps receives your position to name it."]),
            (
                "Apple Health",
                [
                    "In waking hours, the life-time share can use your sleep from Apple Health.",
                    "It reads only sleep, keeps only an average in memory, and stores, writes, and sends nothing.",
                ]
            ),
            (
                "Diagnostics",
                [
                    "Diagnostics are off until you turn them on.",
                    "A report has no amounts, names, or notes, and you see it before you send it.",
                ]
            ),
            ("No tracking", ["Veyrandi has no ads, no analytics, and no tracking."]),
        ]

        var body: some View {
            LumenForm {
                ForEach(Array(Self.sections.enumerated()), id: \.offset) { _, section in
                    Section {
                        ForEach(Array(section.1.enumerated()), id: \.offset) { _, line in Text.shell(line) }
                    } header: {
                        Text.shell(section.0)
                    }
                }
            }
            .navigationTitle(Text.shell("Privacy policy")).toolbarTitleDisplayMode(.inline)
            .accessibilityIdentifier("native.settings.about.privacyPolicyText")
        }
    }

    private struct NativeLicenseText: View {
        let license: NativeOpenSourceLicense

        var body: some View {
            ScrollView {
                Group {
                    if let text = license.text {
                        Text(verbatim: text).textSelection(.enabled)
                    } else {
                        Text.shell("This license could not be opened.")
                    }
                }
                .font(Font.allo(.footnote)).frame(maxWidth: .infinity, alignment: .leading).padding()
            }
            .lumenPage()
            .navigationTitle(Text(verbatim: license.name)).toolbarTitleDisplayMode(.inline)
            .accessibilityIdentifier("native.settings.about.licenseText")
        }
    }
#endif
