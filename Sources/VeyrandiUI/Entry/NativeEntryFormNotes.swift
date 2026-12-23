#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeEntryArchivedAccountBanner: View {
        let entry: NativeEntrySession
        @Environment(\.amountsHidden) private var hidden

        private var archived: Account? {
            guard let book = entry.book, let source = entry.draft?.source,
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

    struct NativeEntryDuplicateHint: View {
        let entry: NativeEntrySession
        @Environment(\.locale) private var locale

        var body: some View {
            if let draft = entry.draft, !entry.outcomeUnresolved, let book = entry.book,
                let match = NativeEntryDuplicate.match(
                    draft, book: book, arithmetic: entry.defaults?.arithmetic == true)
            {
                Label {
                    Text.shell("Possible duplicate: a record with this amount is saved on this day.")
                        .fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: "exclamationmark.triangle")
                }
                .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                .accessibilityIdentifier("native.entry.duplicate")
                .id(match.id)
            }
        }
    }

    struct NativeEntryCategoryChipRow: View {
        let entry: NativeEntrySession
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @ScaledMetric(relativeTo: .subheadline) private var glyphSize: CGFloat = 16

        var body: some View {
            if let book = entry.book, let draft = entry.draft, draft.purpose != .depositExposure,
                let today = NativeFinancialDay.from(entry.instant(referenceDate))
            {
                let chips = NativeEntryCategoryChips.chips(
                    for: draft.kind, in: book, today: today, excluding: draft.eventID)
                if !chips.isEmpty, textSize < .accessibility3 {
                    ViewThatFits(in: .horizontal) {
                        grid(chips, columns: 3, draft: draft).fixedSize(horizontal: true, vertical: false)
                        grid(chips, columns: 2, draft: draft).fixedSize(horizontal: true, vertical: false)
                        grid(chips, columns: 1, draft: draft)
                    }
                    .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
                }
            }
        }

        private func grid(_ chips: [VeyrandiCore.Category], columns: Int, draft: NativeEntryDraft) -> some View {
            VStack(alignment: .leading, spacing: 4) {
                row(chips.prefix(columns), draft: draft)
                if chips.count > columns {
                    row(chips.dropFirst(columns).prefix(columns), draft: draft)
                }
            }
        }

        private func row(_ chips: ArraySlice<VeyrandiCore.Category>, draft: NativeEntryDraft) -> some View {
            HStack(spacing: 4) {
                ForEach(chips, id: \.id) { category in
                    let reference = ScopedReference<VeyrandiCore.Category>(spaceID: entry.spaceID, id: category.id)
                    let selected = draft.category == reference
                    Button {
                        entry.updateInput { $0.category = selected ? nil : reference }
                    } label: {
                        let style = NativeEntityStyle(.of(category))
                        HStack(spacing: 4) {
                            Image(style.glyph, bundle: .presentation)
                                .resizable().scaledToFit()
                                .frame(width: glyphSize, height: glyphSize)
                                .foregroundStyle(style.color)
                                .accessibilityHidden(true)
                            Text(verbatim: category.name)
                                .font(Font.allo(.subheadline))
                                .foregroundStyle(Color.primary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .background {
                            Capsule().fill(.quaternary)
                            Capsule().fill(OverviewColors.category(category.color).opacity(selected ? 0.16 : 0))
                            Capsule().inset(by: 1).trim(from: 0, to: selected ? 1 : 0)
                                .stroke(.tint, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                        }
                        .animation(reduceMotion ? nil : Motion.settle(Motion.fast), value: selected)
                        .frame(minWidth: 44, minHeight: 44).contentShape(.rect)
                    }
                    .buttonStyle(.lumenPress)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                    .accessibilityIdentifier("native.entry.categoryChip.\(category.name)")
                }
            }
        }
    }

    struct NativeEntrySavedSummary: View {
        let entry: NativeEntrySession
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            if let receipt = entry.receipt, let book = entry.book {
                VStack(spacing: 4) {
                    if hidden {
                        Text(verbatim: "••••")
                            .accessibilityLabel(Text.shell("Amount hidden"))
                            .accessibilityIdentifier("native.entry.saved.amount")
                    } else {
                        details(receipt, book: book)
                    }
                }
            } else {
                Text.shell("Your record is stored in this space.")
            }
        }

        @ViewBuilder private func details(_ receipt: NativeEntryReceipt, book: LedgerBook) -> some View {
            let event = receipt.event
            amount(receipt.sourceAmount, identifier: "native.entry.saved.amount")
            if let payee = event.components.compactMap(\.counterparty).first.flatMap({ reference in
                book.catalog.counterparties.first { $0.id == reference.id }?.name
            }) {
                Text(verbatim: payee)
            }
            account(receipt.source, book: book)
            if event.content.classifications.count == 1,
                let reference = event.content.classifications.first?.category,
                let category = book.catalog.categories.first(where: { $0.id == reference.id })
            {
                Text(verbatim: category.name).font(Font.allo(.subheadline))
            }
            if let fee = receipt.fee {
                HStack {
                    Text.shell("Fee included")
                    Text(verbatim: Localizer(locale: locale).money(fee))
                        .monospacedDigit().accessibilityIdentifier("native.entry.saved.fee")
                }
                .font(Font.allo(.subheadline))
            }
            if let credit = receipt.credit {
                account(credit.accountUnit, book: book)
                amount(credit.amount, identifier: "native.entry.saved.received")
            }
        }

        @ViewBuilder private func account(_ ref: ScopedReference<AccountUnit>, book: LedgerBook) -> some View {
            if let unit = book.units.first(where: { $0.id == ref.id }),
                let account = book.accounts.first(where: { $0.id == unit.account.id })
            {
                Text(verbatim: account.name).font(Font.allo(.subheadline))
            }
        }

        private func amount(_ value: Money, identifier: String) -> some View {
            let formatted = Localizer(locale: locale).money(value, signed: true)
            return ViewThatFits(in: .horizontal) {
                Text(verbatim: formatted)
                    .font(Lumen.figureFont(34, weight: .bold, relativeTo: .largeTitle)).fixedSize()
                Text(verbatim: formatted)
                    .font(Font.allo(.body)).monospacedDigit().fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(.primary)
            .accessibilityIdentifier(identifier)
        }
    }

    extension NativeEntryForm {
        func keyboard(for keyPath: WritableKeyPath<NativeEntryDraft, String>) -> UIKeyboardType {
            guard widthClass == .compact else { return .numbersAndPunctuation }
            let sums = keyPath == \.amountText && entry.defaults?.arithmetic == true
            return sums || entry.defaults?.keypad == .calculator ? .numbersAndPunctuation : .decimalPad
        }
    }
#endif
