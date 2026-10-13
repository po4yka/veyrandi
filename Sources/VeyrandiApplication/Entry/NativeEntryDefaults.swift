public import VeyrandiCore

public enum NativeEntryMode: String, CaseIterable, Hashable, Sendable {
    case chooseMethod, amountFirst, fullForm
}

/// Presentation preference belongs to this person/app; account choices keep their original space scope.
public struct NativeEntryDefaults: Hashable, Sendable {
    public let mode: NativeEntryMode
    public let defaultUnits: [ScopedReference<AccountUnit>]
    public let revision: Revision

    public init(
        mode: NativeEntryMode = .chooseMethod, defaultUnits: [ScopedReference<AccountUnit>] = [],
        revision: Revision = .initial
    ) throws {
        guard Set(defaultUnits.map(\.spaceID)).count == defaultUnits.count else {
            throw DomainValidationError.duplicateIdentity
        }
        self.mode = mode
        self.defaultUnits = defaultUnits
        self.revision = revision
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
        return try .init(mode: mode, defaultUnits: units, revision: revision)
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
