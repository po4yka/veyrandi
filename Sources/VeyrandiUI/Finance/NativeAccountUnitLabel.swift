public import Foundation
public import VeyrandiCore

public enum NativeAccountUnitLabel {
    public static func text(
        for reference: ScopedReference<AccountUnit>, in book: LedgerBook, hidden: Bool, locale: Locale
    ) throws -> String {
        try reference.require(spaceID: book.spaceID)
        guard Set(book.units.map(\.id)).count == book.units.count,
            Set(book.accounts.map(\.id)).count == book.accounts.count
        else { throw DomainValidationError.duplicateIdentity }
        guard let index = book.units.firstIndex(where: { $0.id == reference.id }) else {
            throw DomainValidationError.missingReference("display account unit")
        }
        let unit = book.units[index]
        try unit.metadata.require(spaceID: book.spaceID)
        try unit.account.require(spaceID: book.spaceID)
        guard let account = book.accounts.first(where: { $0.id == unit.account.id }) else {
            throw DomainValidationError.missingReference("display account")
        }
        try account.metadata.require(spaceID: book.spaceID)
        if hidden { return Localizer(locale: locale)("Account \(index + 1) · \(unit.currency.code)") }
        return account.name + " · " + unit.currency.code
    }

    public static func textIfInBook(
        for reference: ScopedReference<AccountUnit>, in book: LedgerBook, hidden: Bool, locale: Locale
    ) -> String? {
        guard reference.spaceID == book.spaceID,
            Set(book.units.map(\.id)).count == book.units.count,
            Set(book.accounts.map(\.id)).count == book.accounts.count,
            let index = book.units.firstIndex(where: { $0.id == reference.id })
        else { return nil }
        let unit = book.units[index]
        guard unit.metadata.spaceID == book.spaceID, unit.account.spaceID == book.spaceID,
            let account = book.accounts.first(where: { $0.id == unit.account.id }),
            account.metadata.spaceID == book.spaceID
        else { return nil }
        if hidden { return Localizer(locale: locale)("Account \(index + 1) · \(unit.currency.code)") }
        return account.name + " · " + unit.currency.code
    }
}
