#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    /// The saved drafts that Add offers to continue.
    struct NativeEntryRetainedDrafts: View {
        let entry: NativeEntrySession
        let hidden: Bool
        let open: () -> Void

        var body: some View {
            if !entry.retained.isEmpty {
                Section {
                    ForEach(entry.retained, id: \.id) { draft in
                        Button {
                            Task {
                                await entry.resume(draft); open()
                            }
                        } label: {
                            VStack(alignment: .leading) {
                                if hidden {
                                    Text.shell("Record")
                                } else {
                                    Text.shell(LocalizedStringKey(draft.kind.rawValue.capitalized))
                                    Text(verbatim: draft.note).lineLimit(2).foregroundStyle(.secondary)
                                }
                            }
                        }
                        .accessibilityIdentifier("native.entry.draft.\(draft.id.uuidString)")
                    }
                } header: {
                    Text.shell("Drafts")
                }
            }
        }
    }
#endif
