import Foundation
import VeyrandiCore
import VeyrandiPresentation

enum NativeTimeZoneName {
    static let identifiers = Array(Set(TimeZone.knownTimeZoneIdentifiers + ["UTC"])).sorted()

    static func name(_ identifier: String, locale: Locale) -> String {
        TimeZone(identifier: identifier)?.localizedName(for: .generic, locale: locale) ?? identifier
    }

    static func matches(_ identifier: String, name: String, query: String) -> Bool {
        let query = query.trimmingCharacters(in: .whitespaces)
        return query.isEmpty || name.containsInSearch(query)
            || identifier.replacingOccurrences(of: "_", with: " ").containsInSearch(query)
    }
}

#if os(iOS)
    import SwiftUI

    struct NativeTimeZoneLink: View {
        @Binding var zone: String
        @Environment(\.locale) private var locale

        var body: some View {
            NavigationLink {
                NativeTimeZoneList(zone: $zone)
            } label: {
                LabeledContent {
                    NativeTimeZoneText(identifier: zone, locale: locale)
                } label: {
                    Text.shell("Time zone")
                }
            }
        }
    }

    struct NativeTimeZoneText: View {
        let identifier: String
        let locale: Locale

        var body: some View {
            VStack(alignment: .trailing) {
                Text(verbatim: NativeTimeZoneName.name(identifier, locale: locale))
                Text(verbatim: identifier).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
            }
        }
    }

    private struct NativeTimeZoneList: View {
        @Binding var zone: String
        @Environment(\.locale) private var locale
        @Environment(\.dismiss) private var dismiss
        @State private var query = ""
        @State private var names: [String: String] = [:]

        var body: some View {
            LumenList {
                ForEach(
                    NativeTimeZoneName.identifiers.filter {
                        NativeTimeZoneName.matches($0, name: names[$0] ?? $0, query: query)
                    }, id: \.self
                ) { identifier in
                    Button {
                        zone = identifier
                        dismiss()
                    } label: {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(verbatim: names[identifier] ?? identifier)
                                Text(verbatim: identifier).font(Font.allo(.footnote)).foregroundStyle(
                                    Lumen.secondaryInk)
                            }
                            Spacer()
                            if zone == identifier { Image(systemName: "checkmark") }
                        }
                    }
                    .foregroundStyle(Color.primary)
                    .accessibilityAddTraits(zone == identifier ? .isSelected : [])
                }
            }
            .searchable(text: $query)
            .navigationTitle(Text.shell("Time zone"))
            .accessibilityIdentifier("native.settings.dailyLoggingZoneList")
            .task(id: locale) {
                names = Dictionary(
                    uniqueKeysWithValues: NativeTimeZoneName.identifiers.map {
                        ($0, NativeTimeZoneName.name($0, locale: locale))
                    })
            }
        }
    }
#endif
