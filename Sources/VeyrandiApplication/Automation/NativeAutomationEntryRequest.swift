public import Foundation
public import VeyrandiCore

public enum NativeAutomationEntryFailure: Error, Hashable, Sendable {
    case bookChanged, missingAccount, sameAccount, missingCategory, invalidAmount, unsupportedCurrency, currencyMismatch

    /// The person can correct this failure with a new amount. A Shortcuts run can fill a required amount with a
    /// default in the device currency, so the action asks for the amount again instead of ending.
    public var asksForAmount: Bool {
        switch self {
        case .invalidAmount, .unsupportedCurrency, .currencyMismatch: true
        case .bookChanged, .missingAccount, .sameAccount, .missingCategory: false
        }
    }
}

/// A typed Record action input. It holds stable identifiers only and is not a financial write: the host app turns it
/// into an unsaved draft for the normal form, and the shared ledger path saves it after review.
public struct NativeAutomationEntryRequest: Hashable, Sendable, Codable {
    /// Two requests with the same values are two requests: the person sent the action twice.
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

    /// Checks the request against the current catalog. A name never replaces a missing identifier.
    public func validate(in catalog: NativeAutomationCatalog) throws(NativeAutomationEntryFailure) {
        _ = try checkedMoney(in: catalog)
    }

    /// The draft to review. It re-checks the current book, because the catalog can be older than the ledger.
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
        guard let code = try? Currency(code: currency) else { throw .unsupportedCurrency }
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
