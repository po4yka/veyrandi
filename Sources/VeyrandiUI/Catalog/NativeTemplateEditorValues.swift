#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeTemplateEditorValues: Equatable {
        var kind: NativeEntryKind
        var currency: Currency?
        var account: ScopedReference<AccountUnit>?
        var category: ScopedReference<VeyrandiCore.Category>?
        var tags: Set<ScopedReference<Tag>>
        var note: String
        var amount: String
        let inputLocale: Locale
        let original: EntryTemplate?

        init(_ value: EntryTemplate?, locale: Locale) {
            original = value; inputLocale = locale
            kind = value?.candidate.purpose == .income ? .income : .expense
            currency = value?.currency; account = value?.candidate.accountUnit; category = value?.candidate.category
            tags = value?.details.associations.tags ?? []; note = value?.details.note ?? ""
            amount =
                value?.candidate.amount.map { money in
                    money.amount.decimalValue.formatted(
                        .number.locale(locale).grouping(.never)
                            .precision(.fractionLength(money.currency.minorUnits)))
                } ?? ""
        }
        var canReview: Bool {
            guard let currency else { return false }
            guard !amount.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return true }
            guard let money = LocalizedMoneyInput.money(amount, currency: currency, locale: inputLocale) else {
                return false
            }
            return money.isPositive
        }
        mutating func selectAccount(_ reference: ScopedReference<AccountUnit>?, in book: LedgerBook) {
            account = reference
            if let unit = book.units.first(where: { $0.id == reference?.id }) { selectCurrency(unit.currency) }
        }
        mutating func selectCurrency(_ value: Currency?) {
            if currency != value { amount = "" }
            currency = value
        }
        func value(name: String, id: EntityID<EntryTemplate>, metadata: RecordMetadata) throws -> EntryTemplate {
            guard let currency else { throw DomainValidationError.invalidValue("template currency") }
            let money =
                amount.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? nil : try LocalizedMoneyInput.parse(amount, currency: currency, locale: inputLocale)
            let links = original?.details.associations
            return try .init(
                id: id, metadata: metadata, name: name, currency: currency,
                candidate: .init(
                    purpose: kind == .income ? .income : .expense, accountUnit: account, amount: money,
                    dates: original?.candidate.dates, category: category),
                details: .init(
                    note: note.isEmpty ? nil : note,
                    excludedFromReports: original?.details.excludedFromReports ?? false,
                    associations: .init(
                        counterparty: links?.counterparty, tags: tags,
                        attachments: links?.attachments ?? [], contexts: links?.contexts ?? [], place: links?.place)))
        }
    }
#endif
