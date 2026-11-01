#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    struct NativeCatalogTagSelection: View {
        let book: LedgerBook
        @Binding var selected: Set<ScopedReference<Tag>>
        var identifierPrefix = "native.entry.tag"
        var body: some View {
            ForEach(
                book.catalog.tags.filter {
                    $0.metadata.state.isActive || selected.contains(.init(spaceID: book.spaceID, id: $0.id))
                }, id: \.id
            ) { value in
                Toggle(isOn: binding(value)) {
                    VStack(alignment: .leading) {
                        Text(verbatim: value.name)
                        if !value.metadata.state.isActive { Text.shell("Archived") }
                    }
                }
                .accessibilityIdentifier("\(identifierPrefix).\(value.id.rawValue.uuidString)")
            }
        }
        private func binding(_ value: Tag) -> Binding<Bool> {
            let reference = ScopedReference<Tag>(spaceID: book.spaceID, id: value.id)
            return .init(
                get: { selected.contains(reference) },
                set: { enabled in
                    if enabled { selected.insert(reference) } else { selected.remove(reference) }
                })
        }
    }
#endif
