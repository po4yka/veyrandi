#if os(iOS)
    import MapKit
    import Observation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The Location level: a typed name, the current place, saved places first, then Apple Maps results. Done gives
    /// the choice to `save`. Search and saved places work when location access is off.
    struct NativeLocationLevel<Status: View>: View {
        let removable: Bool
        let locked: Bool
        let inputChanged: () -> Void
        let save: (NativeRecordPlaceChoice) async -> Void
        @ViewBuilder let status: Status
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeSharingSession) private var sharing
        @Environment(\.dismiss) private var dismiss
        @State private var search = NativePlaceSearch()
        @State private var access = NativeLocationAccessMonitor()
        @State private var name: String
        @State private var typed = false
        @State private var saved: ScopedReference<Place>?
        @State private var result: NativeRecordPlaceResult?
        @State private var chosenResult: String?
        @State private var resolving: Task<Void, Never>?
        @State private var saving: Task<Void, Never>?
        @State private var locating = false
        @State private var currentPlaceFailed = false

        init(
            name: String, saved: ScopedReference<Place>?, result: NativeRecordPlaceResult? = nil, removable: Bool,
            locked: Bool,
            inputChanged: @escaping () -> Void, save: @escaping (NativeRecordPlaceChoice) async -> Void,
            @ViewBuilder status: () -> Status
        ) {
            self.removable = removable
            self.locked = locked
            self.inputChanged = inputChanged
            self.save = save
            self.status = status()
            _name = State(initialValue: name)
            _saved = State(initialValue: saved)
            _result = State(initialValue: result)
        }

        private var places: [Place] { ledger.book?.catalog.places.filter(\.metadata.state.isActive) ?? [] }
        private var query: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
        private var matches: [Place] {
            places.filter { "\($0.name) \($0.address ?? "")".localizedStandardContains(query) }
        }

        var body: some View {
            List {
                status
                Section {
                    TextField(text: typedName) { Text.shell("Place") }
                        .submitLabel(.done)
                        .onSubmit(saveChoice)
                        .disabled(locked)
                        .accessibilityIdentifier("native.record.location.name")
                    NativeLocationCurrentRow(
                        off: access.access.showsOffNote, locating: locating, failed: currentPlaceFailed,
                        disabled: locked, action: useCurrentPlace)
                }
                if typed, !query.isEmpty {
                    suggestions
                } else if access.access.showsOffNote {
                    savedPlaces(places)
                }
                if removable {
                    Section {
                        Button(role: .destructive) {
                            remove()
                        } label: {
                            Text.shell("Remove location")
                        }
                        .disabled(locked)
                        .accessibilityIdentifier("native.record.location.remove")
                    }
                }
                Section {
                } footer: {
                    NativeLocationDisclosure(shared: sharing?.access != nil)
                }
            }
            .navigationTitle(Text.shell("Location"))
            .toolbarTitleDisplayMode(.inline)
            .toolbar { controls }
            .onDisappear {
                resolving?.cancel()
                search.cancel()
                if !locked { saving?.cancel() }
            }
        }

        @ToolbarContentBuilder private var controls: some ToolbarContent {
            ToolbarItem(placement: .cancellationAction) {
                Button {
                    resolving?.cancel()
                    saving?.cancel()
                    dismiss()
                } label: {
                    Text.shell("Cancel")
                }
                .disabled(locked)
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(action: saveChoice) { Text.shell("Done") }
                    .disabled(locked)
                    .accessibilityIdentifier("native.record.location.done")
            }
        }

        @ViewBuilder private func savedPlaces(_ shown: [Place]) -> some View {
            if !shown.isEmpty {
                Section {
                    ForEach(shown, id: \.id) { place in
                        let reference = ScopedReference<Place>(spaceID: place.metadata.spaceID, id: place.id)
                        NativeRecordLocationChoice(
                            title: place.name, detail: place.address, noPosition: place.location == nil,
                            selected: saved == reference && chosenResult == nil && place.name == query,
                            identifier: "saved.\(place.id.rawValue.uuidString)"
                        ) {
                            resolving?.cancel()
                            // A cancelled task does not clear its own progress, and Done must not wait for it.
                            resolving = nil
                            locating = false
                            inputChanged()
                            saved = reference
                            result = nil
                            chosenResult = nil
                            name = place.name
                        }
                        .disabled(locked)
                    }
                } header: {
                    Text.shell("Saved places")
                }
            }
        }

        @ViewBuilder private var suggestions: some View {
            savedPlaces(matches)
            if !search.completions.isEmpty {
                Section {
                    ForEach(search.completions, id: \.self) { completion in
                        let key = NativePlaceSearch.key(completion)
                        NativeRecordLocationChoice(
                            title: completion.title, detail: completion.subtitle, noPosition: false,
                            selected: chosenResult == key, identifier: "result.\(completion.title)"
                        ) {
                            choose(completion, key: key)
                        }
                        .disabled(locked)
                    }
                } header: {
                    Text.shell("Apple Maps")
                }
            }
            Section {
            } footer: {
                if matches.isEmpty, search.completions.isEmpty {
                    Text.shell("No results. Done saves the name without a map position.")
                } else {
                    Text.shell(
                        """
                        Choose a result to keep its map position. \
                        Done without a choice saves the name without a map position.
                        """)
                }
            }
        }
    }

    extension NativeLocationLevel {
        private var typedName: Binding<String> {
            Binding(
                get: { name },
                set: { value in
                    let limited = String(value.prefix(80))
                    guard limited != name else { return }
                    resolving?.cancel()
                    saving?.cancel()
                    inputChanged()
                    name = limited
                    typed = true
                    chosenResult = nil
                    result = nil
                    locating = false
                    currentPlaceFailed = false
                    if let saved, places.first(where: { $0.id == saved.id })?.name != limited { self.saved = nil }
                    search.update(query: limited.trimmingCharacters(in: .whitespacesAndNewlines))
                })
        }

        /// A failed or slow search keeps the typed name, which saves without a map position.
        private func choose(_ completion: MKLocalSearchCompletion, key: String) {
            resolving?.cancel()
            locating = false
            inputChanged()
            chosenResult = key
            resolving = Task {
                let value = await NativePlaceTimeLimit.value { await search.resolve(completion) } ?? nil
                guard !Task.isCancelled else { return }
                guard let value else {
                    chosenResult = nil
                    return
                }
                saved = nil
                result = value
                name = value.name
            }
        }

        /// A failure keeps the typed name. Done waits at most for the time limit of the current place.
        private func useCurrentPlace() {
            resolving?.cancel()
            inputChanged()
            chosenResult = nil
            currentPlaceFailed = false
            locating = true
            resolving = Task {
                let value = try? await NativeCurrentPlace.resolve()
                guard !Task.isCancelled else { return }
                locating = false
                guard let value else {
                    currentPlaceFailed = !access.access.showsOffNote
                    return
                }
                saved = nil
                result = value
                name = value.name
                typed = false
            }
        }

        /// Done waits for a chosen result, so the person gets the choice that the row shows.
        private func saveChoice() {
            saving?.cancel()
            saving = Task {
                await resolving?.value
                guard !Task.isCancelled else { return }
                await save(.init(name: name, saved: saved, result: result))
            }
        }

        private func remove() {
            resolving?.cancel()
            saving?.cancel()
            saving = Task { await save(.removed) }
        }
    }

    /// Access is asked only when the person chooses this action. Denied access removes the action.
    private struct NativeLocationCurrentRow: View {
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
                .font(.footnote)
                .foregroundStyle(.secondary)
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
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    /// `shared`: the access record loads with the book and exists only after the space is shared.
    private struct NativeLocationDisclosure: View {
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

    /// One saved place or one Apple Maps result of the Location level.
    private struct NativeRecordLocationChoice: View {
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
                        .font(.footnote)
                        .foregroundStyle(.secondary)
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

    /// Apple Maps completions for the typed text. Nothing is sent until the person types.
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
            guard let item = try? await search.start().mapItems.first, !Task.isCancelled else { return nil }
            let coordinate = item.location.coordinate
            return NativeRecordPlaceResult(
                name: item.name ?? completion.title,
                location: try? GeoLocation(latitude: coordinate.latitude, longitude: coordinate.longitude),
                address: item.address?.fullAddress)
        }
    }
#endif
