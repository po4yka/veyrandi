public import Foundation
public import VeyrandiCore

public enum NativeAutomationEntryFailure: Error, Hashable, Sendable {
    case bookChanged, missingAccount, sameAccount, missingCategory, invalidAmount, unsupportedCurrency, currencyMismatch

    public var asksForAmount: Bool {
        switch self {
        case .invalidAmount, .unsupportedCurrency, .currencyMismatch: true
        case .bookChanged, .missingAccount, .sameAccount, .missingCategory: false
        }
    }
}

public struct NativeAutomationEntryRequest: Hashable, Sendable, Codable {
    public let id: UUID
    public let spaceID: UUID
    public let kind: NativeEntryKind
    public let amountText: String
    public let currency: String
    public let date: FinancialDate
    public let sourceUnitID: UUID
    public let destinationUnitID: UUID?
    public let categoryID: UUID?
    public let note: String

    public init(
        spaceID: UUID, kind: NativeEntryKind, amountText: String, currency: String, date: FinancialDate,
        sourceUnitID: UUID, destinationUnitID: UUID?, categoryID: UUID?, note: String, id: UUID = UUID()
    ) {
        self.id = id; self.spaceID = spaceID; self.kind = kind; self.amountText = amountText; self.currency = currency
        self.date = date; self.sourceUnitID = sourceUnitID; self.destinationUnitID = destinationUnitID
        self.categoryID = categoryID; self.note = note
    }

    public func validate(in catalog: NativeAutomationCatalog) throws(NativeAutomationEntryFailure) {
        _ = try checkedMoney(in: catalog)
    }

    public func importDraft(in book: LedgerBook, locale: Locale, store: any NativeEntryDraftImporting) async throws
        -> UUID?
    {
        let draft = try draft(in: book, locale: locale)
        return try await store.importDrafts([draft], requestID: id)
    }

    public func draft(in book: LedgerBook, locale: Locale) throws(NativeAutomationEntryFailure) -> NativeEntryDraft {
        let catalog = NativeAutomationCatalog.make(
            book: book, spaceName: "", today: date, upcoming: [], amountsHidden: true)
        let money = try checkedMoney(in: catalog)
        let space = book.spaceID
        var draft = NativeEntryDraft(spaceID: space, date: date, kind: kind, inputLocaleIdentifier: locale.identifier)
        draft.amountText = money.amount.decimalValue.formatted(
            .number.locale(locale).precision(.fractionLength(money.currency.minorUnits)))
        draft.amountCurrency = money.currency
        draft.source = .init(spaceID: space, id: .init(sourceUnitID))
        draft.destination = destinationUnitID.map { .init(spaceID: space, id: .init($0)) }
        draft.checkDestination(in: book)
        draft.category = categoryID.map { .init(spaceID: space, id: .init($0)) }
        draft.note = note
        return draft
    }

    // swiftlint:disable:next cyclomatic_complexity
    private func checkedMoney(in catalog: NativeAutomationCatalog) throws(NativeAutomationEntryFailure) -> Money {
        guard catalog.spaceID == spaceID else { throw .bookChanged }
        func account(_ id: UUID) -> NativeAutomationCatalog.Item? {
            catalog.items.first { $0.kind == .account && $0.id == id.uuidString }
        }
        guard let source = account(sourceUnitID) else { throw .missingAccount }
        switch kind {
        case .transfer:
            guard let destinationUnitID, account(destinationUnitID) != nil else { throw .missingAccount }
            guard destinationUnitID != sourceUnitID else { throw .sameAccount }
            guard categoryID == nil else { throw .missingCategory }
        case .expense, .income, .refund:
            guard destinationUnitID == nil else { throw .missingAccount }
            if let categoryID {
                let category = catalog.items.first { $0.kind == .category && $0.id == categoryID.uuidString }
                let permitted = kind == .income ? category?.permitsIncome : category?.permitsExpense
                guard permitted == true else { throw .missingCategory }
            }
        }
        guard let code = Currency(isoCode: currency) else { throw .unsupportedCurrency }
        guard source.currency == code.code else { throw .currencyMismatch }
        do {
            let money = try Money(amountText, currency: code)
            try money.requirePositive()
            try money.requireEntryPrecision()
            return money
        } catch {
            throw .invalidAmount
        }
    }
}

extension NativeEntryKind: Codable {}
