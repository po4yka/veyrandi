#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeEntryPriorValue: View {
        let prior: Text
        let field: String
        var undo: (() -> Void)?
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            let layout =
                textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(spacing: 12))
            layout {
                prior.foregroundStyle(Lumen.secondaryInk)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityIdentifier("native.entry.previous.\(field)")
                if let undo {
                    Button(action: undo) { Text.shell("Undo change") }
                        .buttonStyle(.actionCapsule)
                        .accessibilityHint(prior)
                        .accessibilityIdentifier("native.entry.undo.\(field)")
                }
            }
            .font(Font.allo(.footnote))
        }
    }

    extension NativeEntryPriorValue {
        init(value: String, field: String, undo: (() -> Void)? = nil) {
            self.init(prior: Text.shell("Was \(value)"), field: field, undo: undo)
        }
    }

    extension NativeEntryForm {
        @ViewBuilder func previousAccount(destination: Bool = false) -> some View {
            if !hidden, let draft = entry.draft, let original = draft.original {
                let movement = destination ? draft.destinationMovementID : draft.sourceMovementID
                let current = destination ? draft.destination : draft.source
                if let old = original.movements.first(where: { $0.id == movement })?.accountUnit,
                    old != current, let account = unit(old)
                {
                    NativeEntryPriorValue(
                        value: accountUnitLabel(account), field: destination ? "destination" : "account")
                }
            }
        }

        @ViewBuilder var previousAmount: some View {
            if !hidden, let draft = entry.draft, let original = draft.original,
                let amount = original.components.first(where: { $0.purpose != .fee })?.amount,
                amount != parsedInputAmount
            {
                let currency = draft.foreignCurrency ?? unit(draft.source)?.currency
                let shown = Localizer(locale: locale).capitalAmount(amount)
                if amount.currency == currency, amount.hasEntryPrecision {
                    NativeEntryPriorValue(value: shown, field: "amount") {
                        entry.updateInput { $0.amountText = LocalizedMoneyInput.text(amount, locale: inputLocale) }
                    }
                } else {
                    NativeEntryPriorValue(value: shown, field: "amount")
                }
            }
        }

        @ViewBuilder var previousFee: some View {
            if !hidden, let draft = entry.draft, let original = draft.original {
                let localizer = Localizer(locale: locale)
                if let fee = original.components.first(where: { $0.purpose == .fee })?.amount {
                    let currency = unit(draft.source)?.currency
                    let current = currency.flatMap {
                        LocalizedMoneyInput.money(draft.feeText, currency: $0, locale: inputLocale)
                    }
                    if fee != current {
                        let shown = localizer.capitalAmount(fee)
                        if fee.currency == currency, fee.hasEntryPrecision {
                            NativeEntryPriorValue(value: shown, field: "fee") {
                                entry.updateInput { $0.feeText = LocalizedMoneyInput.text(fee, locale: inputLocale) }
                            }
                        } else {
                            NativeEntryPriorValue(value: shown, field: "fee")
                        }
                    }
                } else if !draft.feeText.isEmpty {
                    NativeEntryPriorValue(prior: Text.shell("No previous fee"), field: "fee") {
                        entry.updateInput { $0.feeText = "" }
                    }
                }
            }
        }

        @ViewBuilder var previousCategory: some View {
            if !hidden, let draft = entry.draft, let original = draft.original,
                original.content.classifications.first?.category != draft.category
            {
                let old = original.content.classifications.first?.category
                let category = entry.book?.catalog.categories.first { $0.id == old?.id }
                let name = category?.name ?? Localizer(locale: locale)(old == nil ? "No category" : "Unavailable")
                if old == nil || entry.entryCategories.contains(where: { $0.id == old?.id }) {
                    NativeEntryPriorValue(value: name, field: "category") {
                        entry.updateInput { $0.category = old }
                    }
                } else {
                    NativeEntryPriorValue(value: name, field: "category")
                }
            }
        }

        @ViewBuilder var previousDate: some View {
            if !hidden, let draft = entry.draft, let old = draft.original?.dates.financialDate,
                draft.date != old, let date = NativeFinancialDay.display(old)
            {
                let value = date.formatted(.dateTime.shown(in: locale).year().month().day())
                NativeEntryPriorValue(value: value, field: "date") {
                    entry.updateInput { $0.date = old }
                }
            }
        }
    }

    extension NativeEntryCatalogFields {
        @ViewBuilder func previousPayee(in book: LedgerBook) -> some View {
            if let draft = entry.draft, let event = draft.original {
                let old = event.components.first(where: { $0.purpose != .fee })?.counterparty
                if old != draft.counterparty {
                    let previous = book.catalog.counterparties.first { $0.id == old?.id }
                    let name = previous?.name ?? Localizer(locale: locale)(old == nil ? "Not set" : "Unavailable")
                    if old == nil || previous?.metadata.state.isActive == true {
                        NativeEntryPriorValue(value: name, field: "payee") {
                            entry.updateInput { $0.counterparty = old }
                        }
                    } else {
                        NativeEntryPriorValue(value: name, field: "payee")
                    }
                }
            }
        }

        @ViewBuilder func previousReportSettings(in book: LedgerBook) -> some View {
            if let draft = entry.draft, let event = draft.original {
                if draft.tags != event.eventTags {
                    NativeEntryPriorValue(value: tagNames(event.eventTags, in: book), field: "tags") {
                        entry.updateInput { $0.tags = event.eventTags }
                    }
                }
                let excluded = event.content.annotations.excludedFromReports
                if excluded != draft.excludedFromReports {
                    NativeEntryPriorValue(
                        value: Localizer(locale: locale)(excluded ? "Excluded from reports" : "Included in reports"),
                        field: "reports"
                    ) {
                        entry.updateInput { $0.excludedFromReports = excluded }
                    }
                }
            }
        }

        func tagNames(_ selection: Set<ScopedReference<Tag>>, in book: LedgerBook) -> String {
            if selection.isEmpty { return Localizer(locale: locale)("No tags") }
            let names = book.catalog.tags.compactMap { tag in
                selection.contains(.init(spaceID: book.spaceID, id: tag.id)) ? tag.name : nil
            }
            guard names.count == selection.count else { return Localizer(locale: locale)("Unavailable") }
            return names.joined(separator: ", ")
        }
    }
#endif
