public import Foundation
public import VeyrandiCore

public struct NativeCaptureCard: Hashable, Sendable, Identifiable {
    public var item: NativeCaptureItem
    public var category: ScopedReference<VeyrandiCore.Category>?
    public var categoryName: String?
    public var planned = false
    public var id: UUID { item.id }
    public init(
        item: NativeCaptureItem, category: ScopedReference<VeyrandiCore.Category>? = nil, categoryName: String? = nil
    ) {
        self.item = item; self.category = category; self.categoryName = categoryName
    }
}

public struct NativeCaptureSummary: Hashable, Sendable {
    public enum Noun: Hashable, Sendable { case expense, income, item }
    public struct Entry: Hashable, Sendable {
        public let name: String
        public let amount: Money?
    }
    public let count: Int
    public let noun: Noun
    public let entries: [Entry]
    public let remaining: Int
    public let categoryName: String?
    public let notUnderstood: Int
}

public enum NativeCaptureReview {
    public static func cards(_ result: NativeCaptureResult, book: LedgerBook) -> [NativeCaptureCard] {
        let used = NativeCaptureCategoryHistory(book: book)
        return result.items.map { item in
            var card = NativeCaptureCard(item: item)
            let hint = item.categoryHint?.lowercased()
            let choices = categories(for: item.kind, in: book)
            let last = used.category(named: item.name, isIncome: item.kind == .income)
            if let category = choices.first(where: { $0.name.lowercased() == hint })
                ?? choices.first(where: { $0.id == last })
            {
                card.category = .init(spaceID: book.spaceID, id: category.id)
                card.categoryName = category.name
            }
            return card
        }
    }

    public static func categories(for kind: NativeCaptureItemKind, in book: LedgerBook) -> [VeyrandiCore.Category] {
        book.catalog.categories.filter {
            $0.metadata.state.isActive
                && $0.applicability.permits(
                    kind == .income ? .income : .expense, direction: kind == .income ? .incoming : .outgoing)
        }
    }

    public static func issues(_ card: NativeCaptureCard, unit: AccountUnit?) -> [NativeCaptureIssue] {
        var issues = card.item.issues
        if let code = card.item.currencyCode, let unit, code != unit.currency.code, !issues.contains(.otherCurrency) {
            issues.append(.otherCurrency)
        }
        if card.item.amount == nil, !issues.contains(.missingAmount), !issues.contains(.severalAmounts) {
            issues.append(.missingAmount)
        }
        if let amount = card.item.amount, let unit, !savable(amount, currency: unit.currency) {
            issues.append(.invalidAmount)
        }
        return issues.sorted()
    }

    public static func money(_ card: NativeCaptureCard, unit: AccountUnit?) -> Money? {
        guard let unit, let amount = card.item.amount, amount.isPositive else { return nil }
        let blocking: Set<NativeCaptureIssue> = [.missingAmount, .invalidAmount, .otherCurrency, .repeats]
        guard blocking.isDisjoint(with: issues(card, unit: unit)) else { return nil }
        return Money(amount, currency: unit.currency)
    }

    private static func savable(_ amount: ExactDecimal, currency: Currency) -> Bool {
        amount.isPositive && Money(amount, currency: currency).hasEntryPrecision
    }

    public static func initialSelection(_ cards: [NativeCaptureCard], unit: AccountUnit?) -> Set<UUID> {
        Set(cards.filter { money($0, unit: unit) != nil && issues($0, unit: unit).isEmpty }.map(\.id))
    }

    public static func draft(
        _ card: NativeCaptureCard, unit: AccountUnit, today: FinancialDate, locale: Locale
    ) throws -> (NativeEntryDraft, NativeEntryAmounts) {
        guard let money = money(card, unit: unit) else { throw DomainValidationError.invalidValue("capture amount") }
        var draft = formDraft(card, spaceID: unit.metadata.spaceID, unit: unit, today: today, locale: locale)
        draft.amountText = money.amount.decimalValue.formatted(
            .number.locale(locale).precision(.fractionLength(unit.currency.minorUnits)))
        return (draft, .init(amount: money))
    }

    public static func formDraft(
        _ card: NativeCaptureCard, spaceID: SpaceID, unit: AccountUnit?, today: FinancialDate, locale: Locale
    ) -> NativeEntryDraft {
        var draft = NativeEntryDraft(
            spaceID: spaceID, date: card.item.date ?? today,
            kind: card.item.kind == .income ? .income : .expense, inputLocaleIdentifier: locale.identifier)
        draft.source = unit.map { .init(spaceID: spaceID, id: $0.id) }
        draft.category = card.category
        draft.note = card.item.name
        let amount = card.item.amount.map {
            $0.decimalValue.formatted(.number.locale(locale).precision(.fractionLength(0...38)))
        }
        let currency = card.item.currencyCode.flatMap(Currency.init(isoCode:))
        let unsupported = card.item.currencyCode != nil && currency == nil
        if unsupported || issues(card, unit: unit).contains(.otherCurrency), let amount {
            let original = amount + " " + (card.item.currencyCode ?? "")
            draft.note = draft.note.isEmpty ? original : draft.note + " · " + original
        } else {
            draft.amountCurrency = unit?.currency ?? currency
            draft.amountText = amount ?? ""
        }
        return draft
    }

    public static func summary(
        _ cards: [NativeCaptureCard], selected: Set<UUID>, unit: AccountUnit?, hidden: Bool, notUnderstood: Int
    ) -> NativeCaptureSummary {
        if selected.isEmpty || unit == nil
            || cards.contains(where: {
                $0.planned || !$0.item.issues.isEmpty || money($0, unit: unit) == nil
            })
        {
            return .init(
                count: cards.count, noun: .item, entries: [], remaining: 0, categoryName: nil,
                notUnderstood: notUnderstood)
        }
        let complete = cards.allSatisfy { selected.contains($0.id) }
        let kinds = complete ? Set(cards.map(\.item.kind)) : []
        let noun: NativeCaptureSummary.Noun = kinds == [.expense] ? .expense : kinds == [.income] ? .income : .item
        let named = cards.count > 3 ? Array(cards.prefix(2)) : cards
        let entries = named.map { card in
            let shown = cards.count <= 3 && !hidden && selected.contains(card.id)
            return NativeCaptureSummary.Entry(name: card.item.name, amount: shown ? money(card, unit: unit) : nil)
        }
        let names = Set(cards.map(\.categoryName))
        let chip = complete && !hidden && names.count == 1 && noun != .income ? names.first ?? nil : nil
        return .init(
            count: cards.count, noun: noun, entries: entries, remaining: cards.count > 3 ? cards.count - 2 : 0,
            categoryName: cards.isEmpty ? nil : chip, notUnderstood: notUnderstood)
    }
}

public struct NativeCaptureEnvelope: Hashable, Sendable {
    public enum Sent: Hashable, Sendable {
        case text(characters: Int), transcript(characters: Int), recognizedText(characters: Int, pages: Int)
        case categoryNames(count: Int)
    }
    public enum Kept: String, CaseIterable, Hashable, Sendable {
        case audio, image, file, accounts, balances, otherRecords, location
    }
    public let recipient: NativeCaptureRecipient
    public let sent: [Sent]
    public let kept: [Kept]
    public let payload: String
    public let input: NativeCaptureInput

    public init(input: NativeCaptureInput, recipient: NativeCaptureRecipient) {
        self.recipient = recipient
        payload = input.text
        self.input = input.withoutDocumentName
        var sent: [Sent]
        switch input.source {
        case .text: sent = [.text(characters: input.text.count)]
        case .voice: sent = [.transcript(characters: input.text.count)]
        case .receipt, .document:
            sent = [.recognizedText(characters: input.text.count, pages: max(1, input.pageCount))]
        }
        if !input.categoryNames.isEmpty { sent.append(.categoryNames(count: input.categoryNames.count)) }
        self.sent = sent
        let own: [Kept]
        switch input.source {
        case .text: own = []
        case .voice: own = [.audio]
        case .receipt: own = [.image]
        case .document: own = [.file]
        }
        kept = own + [.accounts, .balances, .otherRecords, .location]
    }

    public var sentShare: Double { Double(sent.count) / Double(sent.count + kept.count) }
}
