#if os(iOS)
    import MapKit
    import Observation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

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
            places.filter { "\($0.name) \($0.address ?? "")".containsInSearch(query) }
        }

        var body: some View {
            LumenList {
                status
                Section {
                    TextField(text: typedName) { Text.shell("Place").foregroundStyle(Lumen.secondaryInk) }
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
                        .buttonStyle(.actionCapsule)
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

        private func useCurrentPlace() {
            resolving?.cancel()
            inputChanged()
            chosenResult = nil
            currentPlaceFailed = false
            locating = true
            resolving = Task {
                let value: NativeRecordPlaceResult?
                do {
                    value = try await NativeCurrentPlace.resolve()
                } catch NativeCurrentPlace.Failure.denied {
                    if !Task.isCancelled { locating = false }
                    return
                } catch {
                    value = nil
                }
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
#endif
