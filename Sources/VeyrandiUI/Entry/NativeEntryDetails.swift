#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeEntryDetails: View {
        let entry: NativeEntrySession
        let hiddenFields: Set<NativeEntryOptionalField>
        let focus: FocusState<String?>.Binding
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @State private var expanded = false

        private var location: String {
            if let choice = entry.draft?.place { return choice.name }
            let event = entry.draft?.original ?? entry.draft?.repeatedEvent
            guard let place = event?.content.annotations.place else { return "" }
            return entry.book?.catalog.places.first { $0.id == place.id }?.name ?? ""
        }

        private var hasLocation: Bool {
            entry.draft?.kind != .transfer
                && (!hiddenFields.contains(.location) || !location.isEmpty || entry.draft?.place != nil)
        }
        private var hasNote: Bool {
            !hiddenFields.contains(.note) || entry.draft?.note.isEmpty == false
                || entry.draft?.original?.content.note != nil
        }

        var body: some View {
            if !hidden, hasLocation || hasNote {
                if entry.inputMode == .amountFirst {
                    fields
                } else {
                    DisclosureGroup(isExpanded: $expanded) {
                        fields
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text.shell(title)
                            if !expanded {
                                Text(verbatim: summary).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                                    .lineLimit(2)
                            }
                        }
                        .accessibilityIdentifier("native.entry.details")
                    }
                    .onChange(of: expanded) { _, open in
                        if !open && focus.wrappedValue == "native.entry.note" { focus.wrappedValue = nil }
                    }
                    .onChange(of: entry.saveWasBlocked) { _, blocked in
                        if blocked { expanded = true }
                    }
                }
            } else if hidden {
                LabeledContent {
                    Text.shell("Amounts are hidden").foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Note and location")
                }
            }
        }

        private var title: LocalizedStringKey {
            if !hasNote { return "Location" }
            return hasLocation ? "Note and location" : "Note"
        }

        private var summary: String {
            let note = entry.draft?.note ?? ""
            let localizer = Localizer(locale: locale)
            var parts: [String] = []
            if hasLocation { parts.append(location.isEmpty ? localizer("Add location") : location) }
            if hasNote { parts.append(note.isEmpty ? localizer("No note") : note) }
            return parts.joined(separator: " · ")
        }

        @ViewBuilder private var fields: some View {
            if hasLocation {
                NativeEntryLocationRow(entry: entry)
                if let event = entry.draft?.original, let choice = entry.draft?.place {
                    let old = event.content.annotations.place
                    let previous = entry.book?.catalog.places.first { $0.id == old?.id }?.name
                    if (previous ?? "") != choice.name || (choice.saved != nil && choice.saved != old) {
                        NativeEntryPriorValue(
                            value: previous ?? Localizer(locale: locale)(old == nil ? "Not set" : "Unavailable"),
                            field: "location"
                        ) {
                            entry.updateInput { $0.place = nil }
                        }
                    }
                }
            }
            if hasNote {
                VStack(alignment: .leading, spacing: 8) {
                    Text.shell("Note").accessibilityHidden(true)
                    TextField(text: note, prompt: Text(verbatim: ""), axis: .vertical) {
                        Text.shell("Note").foregroundStyle(Lumen.secondaryInk)
                    }
                    .accessibilityLabel(Text.shell("Note"))
                    .focused(focus, equals: "native.entry.note")
                    .accessibilityIdentifier("native.entry.note").id("native.entry.note")
                    if let original = entry.draft?.original, note.wrappedValue != (original.content.note ?? "") {
                        let old = original.content.note ?? ""
                        NativeEntryPriorValue(
                            value: old.isEmpty ? Localizer(locale: locale)("No note") : old, field: "note"
                        ) { note.wrappedValue = old }
                    }
                }
            }
        }

        private var note: Binding<String> {
            .init(get: { entry.draft?.note ?? "" }, set: { text in entry.updateInput { $0.note = text } })
        }
    }
#endif
