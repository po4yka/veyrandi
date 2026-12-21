#if os(iOS)
    import MapKit
    import Observation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeLocationCurrentRow: View {
        let off: Bool
        let locating: Bool
        let failed: Bool
        let disabled: Bool
        let action: () -> Void

        var body: some View {
            if off {
                Label {
                    Text.shell("Location is off. Saved places are shown.")
                } icon: {
                    Image(systemName: "location.slash")
                }
                .font(Font.allo(.footnote))
                .foregroundStyle(Lumen.secondaryInk)
                .accessibilityIdentifier("native.record.location.off")
            } else {
                Button(action: action) {
                    HStack {
                        Label {
                            Text.shell("Use current place")
                        } icon: {
                            Image(systemName: "location")
                        }
                        if locating {
                            Spacer(minLength: 8)
                            ProgressView()
                        }
                    }
                }
                .disabled(disabled || locating)
                .accessibilityIdentifier("native.record.location.current")
                if failed {
                    Text.shell("The current place is not available. Search for the place.")
                        .font(Font.allo(.footnote))
                        .foregroundStyle(Lumen.secondaryInk)
                }
            }
        }
    }

    struct NativeLocationDisclosure: View {
        let shared: Bool

        var body: some View {
            VStack(alignment: .leading, spacing: 4) {
                Text.shell(
                    "Place search and the map use Apple Maps, which receives the search text or the map area."
                )
                if shared {
                    Text.shell("Members of this space see the place.")
                }
                Text.shell("Location is not sent for analysis.")
            }
        }
    }

    struct NativeRecordLocationChoice: View {
        let title: String
        let detail: String?
        let noPosition: Bool
        let selected: Bool
        let identifier: String
        let action: () -> Void

        var body: some View {
            Button(action: action) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: title)
                        Group {
                            if let detail, !detail.isEmpty {
                                Text(verbatim: detail)
                            } else if noPosition {
                                Text.shell("No map position")
                            }
                        }
                        .font(Font.allo(.footnote))
                        .foregroundStyle(Lumen.secondaryInk)
                    }
                    Spacer(minLength: 8)
                    if selected { Image(systemName: "checkmark").accessibilityHidden(true) }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(selected ? .isSelected : [])
            .accessibilityIdentifier("native.record.location.\(identifier)")
        }
    }

    @MainActor @Observable
    final class NativePlaceSearch: NSObject, MKLocalSearchCompleterDelegate {
        private(set) var completions: [MKLocalSearchCompletion] = []
        @ObservationIgnored private let completer = MKLocalSearchCompleter()
        @ObservationIgnored private var activeSearch: MKLocalSearch?

        override init() {
            super.init()
            completer.delegate = self
            completer.resultTypes = [.pointOfInterest, .address]
        }

        static func key(_ completion: MKLocalSearchCompletion) -> String {
            "\(completion.title)\n\(completion.subtitle)"
        }

        func update(query: String) {
            if query.isEmpty { completions = [] }
            completer.queryFragment = query
        }

        nonisolated func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
            MainActor.assumeIsolated { completions = self.completer.results }
        }

        nonisolated func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: any Error) {
            MainActor.assumeIsolated { completions = [] }
        }

        func cancel() {
            completer.cancel()
            activeSearch?.cancel()
        }

        func resolve(_ completion: MKLocalSearchCompletion) async -> NativeRecordPlaceResult? {
            activeSearch?.cancel()
            let search = MKLocalSearch(request: .init(completion: completion))
            activeSearch = search
            defer { if activeSearch === search { activeSearch = nil } }
            do {
                guard let item = try await search.start().mapItems.first, !Task.isCancelled else { return nil }
                let coordinate = item.location.coordinate
                return NativeRecordPlaceResult(
                    name: item.name ?? completion.title,
                    location: GeoLocation.ifValid(latitude: coordinate.latitude, longitude: coordinate.longitude),
                    address: item.address?.fullAddress)
            } catch {
                return nil
            }
        }
    }
#endif
