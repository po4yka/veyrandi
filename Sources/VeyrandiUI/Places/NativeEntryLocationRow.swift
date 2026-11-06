#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The Location row of the entry form. The draft keeps the choice, so a new place is added only when the entry
    /// saves. A transfer has no location.
    struct NativeEntryLocationRow: View {
        let entry: NativeEntrySession
        @State private var open = false

        private var earlier: ScopedReference<Place>? {
            (entry.draft?.original ?? entry.draft?.repeatedEvent)?.content.annotations.place
        }

        private var saved: ScopedReference<Place>? { entry.draft?.place.map(\.saved) ?? earlier }

        private var name: String {
            if let choice = entry.draft?.place { return choice.name }
            return earlier.flatMap { reference in
                entry.ledger.book?.catalog.places.first { $0.id == reference.id }?.name
            } ?? ""
        }

        var body: some View {
            if entry.draft?.kind != .transfer {
                Button {
                    open = true
                } label: {
                    LabeledContent {
                        if name.isEmpty { Text.shell("Add location") } else { Text(verbatim: name) }
                    } label: {
                        Text.shell("Location")
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("native.entry.location")
                .sheet(isPresented: $open) {
                    NavigationStack {
                        NativeLocationLevel(
                            name: name, saved: saved, result: entry.draft?.place?.result, removable: !name.isEmpty,
                            locked: false, inputChanged: {},
                            save: { choice in
                                entry.updateInput { $0.place = choice }
                                open = false
                            },
                            status: { EmptyView() })
                    }
                    .environment(entry.ledger)
                }
            }
        }
    }
#endif
