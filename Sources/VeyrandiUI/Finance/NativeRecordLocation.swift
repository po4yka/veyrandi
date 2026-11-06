#if os(iOS)
    import MapKit
    import Observation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The Location row of the record page. A record outside local editing shows its place without an action.
    struct NativeRecordLocationRow: View {
        let event: LedgerEvent
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeSharingSession) private var sharing
        @State private var open = false

        private var name: String? {
            guard let reference = event.content.annotations.place else { return nil }
            return ledger.book?.catalog.places.first { $0.id == reference.id }?.name
        }

        var body: some View {
            if NativeRecordPlace.canEdit(event), sharing?.access?.canWrite != false {
                Button {
                    open = true
                } label: {
                    LabeledContent {
                        if let name { Text(verbatim: name) } else { Text.shell("Add location") }
                    } label: {
                        Text.shell("Location")
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("native.transaction.location")
                .sheet(isPresented: $open) { NativeRecordLocationSheet(event: event, currentName: name ?? "") }
            } else if let name {
                LabeledContent {
                    Text(verbatim: name)
                } label: {
                    Text.shell("Location")
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.transaction.location")
            }
        }
    }

    /// The Location level: a typed name, saved places first, then Apple Maps results. Done saves one correction.
    struct NativeRecordLocationSheet: View {
        let event: LedgerEvent
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeSharingSession) private var sharing
        @Environment(\.dismiss) private var dismiss
        @State private var commit = NativeRecordCommit()
        @State private var search = NativePlaceSearch()
        @State private var name: String
        @State private var typed = false
        @State private var saved: ScopedReference<Place>?
        @State private var result: NativeRecordPlaceResult?
        @State private var chosenResult: String?
        @State private var resolving: Task<Void, Never>?

        init(event: LedgerEvent, currentName: String) {
            self.event = event
            _saved = State(initialValue: event.content.annotations.place)
            _name = State(initialValue: currentName)
        }

        private var places: [Place] { ledger.book?.catalog.places ?? [] }
        private var query: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
        private var matches: [Place] {
            places.filter {
                $0.metadata.state.isActive
                    && "\($0.name) \($0.address ?? "")".localizedStandardContains(query)
            }
        }

        var body: some View {
            NavigationStack {
                List {
                    NativeRecordCommitFailure(commit: commit) { Task { await finish(commit.retry(ledger: ledger)) } }
                    if commit.rejected {
                        Text.shell("The records changed. Close this review and check the current records.")
                    }
                    Section {
                        TextField(text: typedName) { Text.shell("Place") }
                            .submitLabel(.done)
                            .onSubmit(saveChoice)
                            .disabled(commit.locked)
                            .accessibilityIdentifier("native.record.location.name")
                    }
                    if typed, !query.isEmpty { suggestions }
                    if event.content.annotations.place != nil {
                        Section {
                            Button(role: .destructive) {
                                remove()
                            } label: {
                                Text.shell("Remove location")
                            }
                            .disabled(commit.locked)
                            .accessibilityIdentifier("native.record.location.remove")
                        }
                    }
                    Section {
                    } footer: {
                        disclosure
                    }
                }
                .navigationTitle(Text.shell("Location"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar { controls }
            }
            .interactiveDismissDisabled(commit.locked)
        }

        @ToolbarContentBuilder private var controls: some ToolbarContent {
            ToolbarItem(placement: .cancellationAction) {
                Button {
                    dismiss()
                } label: {
                    Text.shell("Cancel")
                }
                .disabled(commit.locked)
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(action: saveChoice) { Text.shell("Done") }
                    .disabled(commit.locked)
                    .accessibilityIdentifier("native.record.location.done")
            }
        }

        private var disclosure: some View {
            VStack(alignment: .leading, spacing: 4) {
                Text.shell(
                    "Place search and the map use Apple Maps, which receives the search text or the map area."
                )
                // The access record loads with the book and exists only after the space is shared.
                if sharing?.access != nil {
                    Text.shell("Members of this space see the place.")
                }
                Text.shell("Location is not sent for analysis.")
            }
        }

        private var typedName: Binding<String> {
            Binding(
                get: { name },
                set: { value in
                    let limited = String(value.prefix(80))
                    guard limited != name else { return }
                    resolving?.cancel()
                    commit.inputChanged()
                    name = limited
                    typed = true
                    chosenResult = nil
                    result = nil
                    if let saved, places.first(where: { $0.id == saved.id })?.name != limited { self.saved = nil }
                    search.update(query: limited.trimmingCharacters(in: .whitespacesAndNewlines))
                })
        }

        @ViewBuilder private var suggestions: some View {
            if !matches.isEmpty {
                Section {
                    ForEach(matches, id: \.id) { place in
                        let reference = ScopedReference<Place>(spaceID: place.metadata.spaceID, id: place.id)
                        NativeRecordLocationChoice(
                            title: place.name, detail: place.address, noPosition: place.location == nil,
                            selected: saved == reference && chosenResult == nil && place.name == query,
                            identifier: "saved.\(place.id.rawValue.uuidString)"
                        ) {
                            resolving?.cancel()
                            commit.inputChanged()
                            saved = reference
                            result = nil
                            chosenResult = nil
                            name = place.name
                        }
                        .disabled(commit.locked)
                    }
                } header: {
                    Text.shell("Saved places")
                }
            }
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
                        .disabled(commit.locked)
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

        /// A failed or slow search keeps the typed name, which saves without a map position.
        private func choose(_ completion: MKLocalSearchCompletion, key: String) {
            resolving?.cancel()
            commit.inputChanged()
            chosenResult = key
            resolving = Task {
                let value = await search.resolve(completion)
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

        /// Done waits for a chosen result, so the person gets the choice that the row shows.
        private func saveChoice() {
            Task {
                await resolving?.value
                await store(name)
            }
        }

        private func remove() {
            resolving?.cancel()
            Task { await store("") }
        }

        private func store(_ name: String) async {
            let saved = saved
            let result = result
            await finish(
                commit.submit(ledger: ledger) { read, instant, id in
                    try NativeRecordPlace.prepare(
                        name: name, saved: saved, result: result,
                        record: .init(spaceID: read.ledger.spaceID, id: event.id), book: read.ledger,
                        deviceID: ledger.deviceID, operationID: id, at: instant)
                })
        }

        private func finish(_ accepted: Bool) {
            if accepted { dismiss() }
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

        func resolve(_ completion: MKLocalSearchCompletion) async -> NativeRecordPlaceResult? {
            let request = MKLocalSearch.Request(completion: completion)
            guard let item = try? await MKLocalSearch(request: request).start().mapItems.first else { return nil }
            let coordinate = item.location.coordinate
            return NativeRecordPlaceResult(
                name: item.name ?? completion.title,
                location: try? GeoLocation(latitude: coordinate.latitude, longitude: coordinate.longitude),
                address: item.address?.fullAddress)
        }
    }
#endif
