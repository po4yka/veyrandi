#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The saved drafts that Add and Transactions offer to continue. Add shows the first three and All drafts.
    struct NativeEntryRetainedDrafts: View {
        let entry: NativeEntrySession
        let hidden: Bool
        var limit: Int?
        let select: (NativeEntryDraft) -> Void
        @State private var deleting: NativeEntryDraft?
        @State private var deleteFailed = false

        init(
            entry: NativeEntrySession, hidden: Bool, limit: Int? = nil, select: @escaping (NativeEntryDraft) -> Void
        ) {
            self.entry = entry; self.hidden = hidden; self.limit = limit; self.select = select
        }

        private var shown: [NativeEntryDraft] { limit.map { Array(entry.retained.prefix($0)) } ?? entry.retained }

        var body: some View {
            if !entry.retained.isEmpty {
                Section {
                    ForEach(shown, id: \.id) { draft in
                        Button {
                            select(draft)
                        } label: {
                            NativeEntryDraftRow(draft: draft, hidden: hidden)
                        }
                        .accessibilityIdentifier("native.entry.draft.\(draft.id.uuidString)")
                        .swipeActions {
                            Button(role: .destructive) {
                                deleting = draft
                            } label: {
                                Label {
                                    Text.shell("Delete")
                                } icon: {
                                    Image(systemName: "trash")
                                }
                            }
                            .accessibilityIdentifier("native.entry.draft.delete")
                        }
                    }
                    if let limit, entry.retained.count > limit {
                        NavigationLink {
                            List {
                                NativeEntryRetainedDrafts(entry: entry, hidden: hidden, select: select)
                            }
                            .navigationTitle(Text.shell("All drafts"))
                        } label: {
                            Text.shell("All drafts")
                        }
                        .accessibilityIdentifier("native.entry.drafts.all")
                    }
                } header: {
                    Text.shell("Drafts · \(entry.retained.count)")
                } footer: {
                    if deleteFailed {
                        Text.shell("The draft was not deleted. Try again.")
                            .accessibilityIdentifier("native.entry.draft.delete.failed")
                    }
                }
                .confirmationDialog(
                    Text.shell("Delete this draft?"),
                    isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                    titleVisibility: .visible
                ) {
                    Button(role: .destructive) {
                        if let value = deleting { Task { deleteFailed = await !entry.deleteRetained(value) } }
                    } label: {
                        Text.shell("Delete draft")
                    }
                    .accessibilityIdentifier("native.entry.draft.delete.confirm")
                } message: {
                    Text.shell("The draft cannot be restored.")
                }
            }
        }
    }

    /// The kind and note of a draft, with the capture method that made it. An untitled draft names its source and day.
    private struct NativeEntryDraftRow: View {
        let draft: NativeEntryDraft
        let hidden: Bool
        @Environment(\.locale) private var locale

        var body: some View {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading) {
                    if hidden {
                        Text.shell("Record")
                    } else {
                        Text.shell(LocalizedStringKey(draft.kind.rawValue.capitalized))
                        Text(verbatim: draft.note.isEmpty ? untitled : draft.note).lineLimit(2).foregroundStyle(
                            .secondary)
                    }
                }
                Spacer(minLength: 8)
                if let source = draft.captureSource {
                    Label {
                        Text.shell(source.badge)
                    } icon: {
                        Image(systemName: source.symbol)
                    }
                    .font(.caption).foregroundStyle(.secondary).labelStyle(.titleAndIcon)
                    .accessibilityIdentifier("native.entry.draft.source")
                }
            }
        }

        private var untitled: String {
            let day =
                NativeFinancialDay.display(draft.date).map { $0.formatted(.dateTime.locale(locale).day().month()) }
                ?? ""
            let source = draft.captureSource.map {
                Localizer(locale: locale)(String.LocalizationValue(stringLiteral: $0.badgeKey))
            }
            return [source ?? Localizer(locale: locale)("Form"), day].filter { !$0.isEmpty }.joined(separator: " · ")
        }
    }

    extension NativeCaptureSource {
        var badgeKey: String {
            switch self {
            case .text: "Text"
            case .voice: "Voice"
            case .receipt: "Receipt"
            case .document: "Document"
            }
        }
        var badge: LocalizedStringKey { LocalizedStringKey(badgeKey) }
        var symbol: String {
            switch self {
            case .text: "text.bubble"
            case .voice: "mic"
            case .receipt: "receipt"
            case .document: "doc"
            }
        }
    }
#endif
