#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// A resumed draft whose account is archived says so and offers the account choice; nothing switches silently.
    struct NativeEntryArchivedAccountBanner: View {
        let entry: NativeEntrySession
        @Environment(\.amountsHidden) private var hidden

        private var archived: Account? {
            guard let book = entry.ledger.book, let source = entry.draft?.source,
                let unit = book.units.first(where: { $0.id == source.id }),
                let account = book.accounts.first(where: { $0.id == unit.account.id }),
                account.metadata.state == .archived
            else { return nil }
            return account
        }

        var body: some View {
            if let archived {
                VStack(alignment: .leading, spacing: 8) {
                    Group {
                        if hidden {
                            Text.shell("This account is archived. Choose another account.")
                        } else {
                            Text.shell("\(archived.name) is archived. Choose another account.")
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    Button {
                        entry.updateInput { $0.source = nil }
                    } label: {
                        Text.shell("Choose account")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.entry.archivedAccount.choose")
                }
                .accessibilityIdentifier("native.entry.archivedAccount")
            }
        }
    }

    /// A saved record on the same day with the same account, type and amount. The hint never blocks Save.
    struct NativeEntryDuplicateHint: View {
        let entry: NativeEntrySession
        @Environment(\.locale) private var locale

        var body: some View {
            if let draft = entry.draft, draft.prepared == nil, let book = entry.ledger.book,
                let match = NativeEntryDuplicate.match(
                    draft, book: book, arithmetic: entry.defaults?.arithmetic == true)
            {
                Label {
                    Text.shell("Possible duplicate: a record with this amount is saved on this day.")
                        .fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: "exclamationmark.triangle")
                }
                .font(.footnote).foregroundStyle(.secondary)
                .accessibilityIdentifier("native.entry.duplicate")
                .id(match.id)
            }
        }
    }

    /// The six categories of the kind that the records of the last 90 days use most, as chips. The picker below
    /// holds All.
    struct NativeEntryCategoryChipRow: View {
        let entry: NativeEntrySession
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate

        var body: some View {
            if let book = entry.ledger.book, let draft = entry.draft,
                let today = NativeFinancialDay.current(referenceDate)
            {
                let chips = NativeEntryCategoryChips.chips(for: draft.kind, in: book, today: today)
                if !chips.isEmpty {
                    ScrollView(.horizontal) {
                        HStack(spacing: 8) {
                            ForEach(chips, id: \.id) { category in
                                let reference = ScopedReference<VeyrandiCore.Category>(
                                    spaceID: book.spaceID, id: category.id)
                                let selected = draft.category == reference
                                Button {
                                    entry.updateInput { $0.category = selected ? nil : reference }
                                } label: {
                                    Label {
                                        Text(verbatim: category.name)
                                    } icon: {
                                        if selected { Image(systemName: "checkmark") }
                                    }
                                    .labelStyle(.titleAndIcon)
                                }
                                .buttonStyle(.actionCapsule)
                                .accessibilityAddTraits(selected ? .isSelected : [])
                                .accessibilityIdentifier("native.entry.categoryChip.\(category.name)")
                            }
                        }
                    }
                    .scrollIndicators(.hidden)
                }
            }
        }
    }

    /// The Saved level: the payee once, then the signed amount as one unit on its own line.
    struct NativeEntrySavedSummary: View {
        let entry: NativeEntrySession
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        private var event: LedgerEvent? {
            guard let id = entry.draft?.eventID else { return nil }
            return entry.ledger.book?.events.first { $0.id == id }
        }

        var body: some View {
            if let event, let book = entry.ledger.book {
                let payee = event.components.compactMap(\.counterparty).first.flatMap { reference in
                    book.catalog.counterparties.first { $0.id == reference.id }?.name
                }
                let movement = event.movements.first
                VStack(spacing: 4) {
                    if let payee, !hidden { Text(verbatim: payee) }
                    if let movement {
                        Text(verbatim: hidden ? "••••" : Localizer(locale: locale).money(movement.amount, signed: true))
                            .monospacedDigit().fixedSize(horizontal: true, vertical: false)
                            .accessibilityIdentifier("native.entry.saved.amount")
                    }
                }
            } else {
                Text.shell("Your record is stored in this space.")
            }
        }
    }
#endif
