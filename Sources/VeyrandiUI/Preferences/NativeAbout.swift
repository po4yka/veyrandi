import Foundation

/// The third-party work that ships in the app. Each text is the unchanged file in the resource bundle.
enum NativeOpenSourceLicense: String, CaseIterable, Identifiable {
    case geist, lucide, thinkingOrbs

    var id: String { rawValue }

    var name: String {
        switch self {
        case .geist: "Geist"
        case .lucide: "Lucide"
        case .thinkingOrbs: "Thinking Orbs"
        }
    }

    private var resource: String {
        switch self {
        case .geist: "OFL"
        case .lucide: "Lucide-LICENSE"
        case .thinkingOrbs: "ThinkingOrbs-LICENSE"
        }
    }

    var text: String? {
        let url =
            Bundle.module.url(forResource: resource, withExtension: "txt")
            ?? Bundle.module.url(forResource: resource, withExtension: "txt", subdirectory: "Fonts")
        return url.flatMap { try? String(contentsOf: $0, encoding: .utf8) }
    }
}

#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    struct NativeAboutSettings: View {
        var body: some View {
            Section {
                LabeledContent {
                    Text(verbatim: version)
                } label: {
                    Text.shell("Version")
                }
                .accessibilityIdentifier("native.settings.about.version")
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
            } header: {
                Text.shell("Licenses").foregroundStyle(Color.primary)
            }
        }

        private var version: String {
            let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String
            return [NativeReleaseNotes.currentVersion, build.map { "(\($0))" }].compactMap { $0 }.joined(separator: " ")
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
                .font(.footnote).frame(maxWidth: .infinity, alignment: .leading).padding()
            }
            .navigationTitle(Text(verbatim: license.name)).toolbarTitleDisplayMode(.inline)
            .accessibilityIdentifier("native.settings.about.licenseText")
        }
    }
#endif
