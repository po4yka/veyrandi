import Foundation
public import VeyrandiCore

public enum NativeEntryMode: String, CaseIterable, Hashable, Sendable {
    case chooseMethod, amountFirst, fullForm
}

public enum NativeEntryDateMode: String, CaseIterable, Hashable, Sendable { case today, lastUsed }
public enum NativeEntryKeypad: String, CaseIterable, Hashable, Sendable { case decimal, calculator }
/// The optional rows of the form that the person can hide.
public enum NativeEntryOptionalField: String, CaseIterable, Hashable, Sendable { case payee, tags, location, note }

/// Presentation preference belongs to this person/app; account and category choices keep their space scope.
public struct NativeEntryDefaults: Hashable, Sendable {
    public let mode: NativeEntryMode
    public let defaultUnits: [ScopedReference<AccountUnit>]
    public let defaultCategories: [ScopedReference<VeyrandiCore.Category>]
    public let dateMode: NativeEntryDateMode
    public let keypad: NativeEntryKeypad
    /// The amount field accepts `12.50+3` and saves the exact sum.
    public let arithmetic: Bool
    public let hiddenFields: Set<NativeEntryOptionalField>
    public let revision: Revision

    public init(
        mode: NativeEntryMode = .chooseMethod, defaultUnits: [ScopedReference<AccountUnit>] = [],
        defaultCategories: [ScopedReference<VeyrandiCore.Category>] = [], dateMode: NativeEntryDateMode = .today,
        keypad: NativeEntryKeypad = .decimal, arithmetic: Bool = false,
        hiddenFields: Set<NativeEntryOptionalField> = [], revision: Revision = .initial
    ) throws {
        guard Set(defaultUnits.map(\.spaceID)).count == defaultUnits.count,
            Set(defaultCategories.map(\.spaceID)).count == defaultCategories.count
        else {
            throw DomainValidationError.duplicateIdentity
        }
        self.mode = mode
        self.defaultUnits = defaultUnits
        self.defaultCategories = defaultCategories
        self.dateMode = dateMode
        self.keypad = keypad
        self.arithmetic = arithmetic
        self.hiddenFields = hiddenFields
        self.revision = revision
    }

    /// The same preferences with another mode, units or revision.
    public func with(  // swiftlint:disable:this function_parameter_count
        mode: NativeEntryMode? = nil, defaultUnits: [ScopedReference<AccountUnit>]? = nil,
        defaultCategories: [ScopedReference<VeyrandiCore.Category>]? = nil, dateMode: NativeEntryDateMode? = nil,
        keypad: NativeEntryKeypad? = nil, arithmetic: Bool? = nil, hiddenFields: Set<NativeEntryOptionalField>? = nil,
        revision: Revision? = nil
    ) throws -> Self {
        try .init(
            mode: mode ?? self.mode, defaultUnits: defaultUnits ?? self.defaultUnits,
            defaultCategories: defaultCategories ?? self.defaultCategories, dateMode: dateMode ?? self.dateMode,
            keypad: keypad ?? self.keypad, arithmetic: arithmetic ?? self.arithmetic,
            hiddenFields: hiddenFields ?? self.hiddenFields, revision: revision ?? self.revision)
    }

    /// The default category of this book, while it is active.
    public func category(in book: LedgerBook) -> ScopedReference<VeyrandiCore.Category>? {
        guard let selected = defaultCategories.first(where: { $0.spaceID == book.spaceID }),
            book.catalog.categories.contains(where: { $0.id == selected.id && $0.metadata.state.isActive })
        else { return nil }
        return selected
    }

    public func selectingCategory(_ category: ScopedReference<VeyrandiCore.Category>?, in book: LedgerBook) throws
        -> Self
    {
        if let category {
            try category.require(spaceID: book.spaceID)
            guard book.catalog.categories.contains(where: { $0.id == category.id && $0.metadata.state.isActive })
            else { throw DomainValidationError.invalidState("inactive default category") }
        }
        var categories = defaultCategories.filter { $0.spaceID != book.spaceID }
        if let category { categories.append(category) }
        return try with(defaultCategories: categories)
    }

    /// Today, or with Last used the date of the newest saved record.
    public func startDate(today: FinancialDate, book: LedgerBook) -> FinancialDate {
        guard dateMode == .lastUsed,
            let newest = book.events.filter({ $0.metadata.state.isActive }).max(by: {
                $0.dates.recordedAt < $1.dates.recordedAt
            })
        else { return today }
        return newest.dates.financialDate
    }

    public func selection(in book: LedgerBook) -> NativeEntryDefaultSelection {
        guard let selected = defaultUnits.first(where: { $0.spaceID == book.spaceID }) else { return .unassigned }
        guard let unit = book.units.first(where: { $0.id == selected.id }), unit.metadata.state.isActive,
            book.accounts.contains(where: { $0.id == unit.account.id && $0.metadata.state.isActive })
        else { return .unavailable(selected) }
        return .available(unit)
    }

    /// Settings validates the exact active unit before accepting this local presentation preference.
    public func selecting(_ unit: ScopedReference<AccountUnit>?, in book: LedgerBook) throws -> Self {
        if let unit {
            try unit.require(spaceID: book.spaceID)
            guard let target = book.units.first(where: { $0.id == unit.id }), target.metadata.state.isActive,
                book.accounts.contains(where: { $0.id == target.account.id && $0.metadata.state.isActive })
            else { throw DomainValidationError.invalidState("inactive default account") }
        }
        var units = defaultUnits.filter { $0.spaceID != book.spaceID }
        if let unit { units.append(unit) }
        return try with(defaultUnits: units)
    }
}

public enum NativeEntryDefaultSelection: Hashable, Sendable {
    case unassigned
    case available(AccountUnit)
    case unavailable(ScopedReference<AccountUnit>)
}

public protocol NativeEntryDefaultsStore: Sendable {
    func read() async throws -> NativeEntryDefaults
    func save(_ value: NativeEntryDefaults, expectedRevision: Revision) async throws -> NativeEntryDefaults
}

/// Amount arithmetic: terms in the input locale joined by `+` and `-`, summed exactly.
public enum NativeEntryArithmetic {
    public static func evaluate(
        _ text: String, maximumFractionDigits: Int, localeIdentifier: String
    ) throws -> ExactDecimal {
        var terms: [(negative: Bool, text: String)] = []
        var current = ""
        var negative = false
        for character in text.trimmingCharacters(in: .whitespaces) {
            if character == "+" || character == "-" || character == "\u{2212}" {
                if current.trimmingCharacters(in: .whitespaces).isEmpty {
                    // Only the first term can start with a sign.
                    guard terms.isEmpty, current.isEmpty, !negative, character != "+" else {
                        throw DomainValidationError.invalidValue("arithmetic term")
                    }
                    negative = true
                    continue
                }
                terms.append((negative, current)); current = ""; negative = character != "+"
            } else {
                current.append(character)
            }
        }
        guard !current.trimmingCharacters(in: .whitespaces).isEmpty else {
            throw DomainValidationError.invalidValue("arithmetic term")
        }
        terms.append((negative, current))
        return try terms.reduce(ExactDecimal.zero) { total, term in
            let value = try NativeLocalizedDecimalInput.parse(
                term.text.trimmingCharacters(in: .whitespaces), maximumFractionDigits: maximumFractionDigits,
                localeIdentifier: localeIdentifier)
            return try term.negative ? total.subtracting(value) : total.adding(value)
        }
    }
}
