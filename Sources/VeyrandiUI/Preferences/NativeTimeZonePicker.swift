import Foundation

/// Time zone names for the daily logging schedule.
enum NativeTimeZoneName {
    static let identifiers = Array(Set(TimeZone.knownTimeZoneIdentifiers + ["UTC"])).sorted()

    static func name(_ identifier: String, locale: Locale) -> String {
        TimeZone(identifier: identifier)?.localizedName(for: .generic, locale: locale) ?? identifier
    }

    /// A zone matches when its localized name or its identifier contains the query.
    static func matches(_ identifier: String, name: String, query: String) -> Bool {
        let query = query.trimmingCharacters(in: .whitespaces)
        return query.isEmpty || name.localizedStandardContains(query)
            || identifier.replacingOccurrences(of: "_", with: " ").localizedStandardContains(query)
    }
}

#if os(iOS)
    import SwiftUI

    /// A time zone row that opens a searchable list of localized zone names.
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

    /// The localized name, with the identifier below it: several identifiers share one generic name.
    struct NativeTimeZoneText: View {
        let identifier: String
        let locale: Locale

        var body: some View {
            VStack(alignment: .trailing) {
                Text(verbatim: NativeTimeZoneName.name(identifier, locale: locale))
                Text(verbatim: identifier).font(.caption).foregroundStyle(.secondary)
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
            List {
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
                                Text(verbatim: identifier).font(.caption).foregroundStyle(.secondary)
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
