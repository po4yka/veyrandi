public import Foundation
public import VeyrandiApplication
public import VeyrandiCore

public struct NativeLocalBookLabels: Sendable {
    private let books: [NativeLocalBook]
    private let indices: [SpaceID: Int]

    public init(fullRegistryBooks: [NativeLocalBook]) throws {
        guard let labels = Self(validating: fullRegistryBooks) else {
            throw DomainValidationError.invalidValue("local book label descriptors")
        }
        self = labels
    }
    public init?(validating fullRegistryBooks: [NativeLocalBook]) {
        guard Set(fullRegistryBooks.map(\.spaceID)).count == fullRegistryBooks.count,
            Set(fullRegistryBooks.map(\.storeID)).count == fullRegistryBooks.count,
            Set(fullRegistryBooks.map(\.location)).count == fullRegistryBooks.count
        else { return nil }
        books = fullRegistryBooks
        indices = Dictionary(
            uniqueKeysWithValues: fullRegistryBooks.enumerated().map { ($0.element.spaceID, $0.offset) })
    }
    public func listedLabel(for book: NativeLocalBook, hidden: Bool, locale: Locale) -> String? {
        guard let index = indices[book.spaceID], books[index] == book else { return nil }
        return hidden ? Self.ordinal(index, locale: locale) : book.name
    }
    public func label(for book: NativeLocalBook, hidden: Bool, locale: Locale) throws -> String {
        guard let label = listedLabel(for: book, hidden: hidden, locale: locale) else {
            throw DomainValidationError.conflict
        }
        return label
    }
    public func label(spaceID: SpaceID, hidden: Bool, locale: Locale) throws -> String {
        guard let index = indices[spaceID] else { throw DomainValidationError.conflict }
        return hidden ? Self.ordinal(index, locale: locale) : books[index].name
    }
    public static func listedScopeLabel(spaceID: SpaceID, orderedSpaceIDs: [SpaceID], locale: Locale) -> String? {
        guard Set(orderedSpaceIDs).count == orderedSpaceIDs.count,
            let index = orderedSpaceIDs.firstIndex(of: spaceID)
        else { return nil }
        return ordinal(index, locale: locale)
    }
    public static func originalScopeLabel(
        spaceID: SpaceID, orderedSpaceIDs: [SpaceID], locale: Locale
    ) throws -> String {
        guard Set(orderedSpaceIDs).count == orderedSpaceIDs.count else {
            throw DomainValidationError.invalidValue("original file source order")
        }
        guard let label = listedScopeLabel(spaceID: spaceID, orderedSpaceIDs: orderedSpaceIDs, locale: locale) else {
            throw DomainValidationError.conflict
        }
        return label
    }
    private static func ordinal(_ index: Int, locale: Locale) -> String {
        Localizer(locale: locale)("Local space \(index + 1)")
    }
}

extension NativeLocalBookLabels {
    func destinationName(for book: NativeLocalBook, hidden: Bool, locale: Locale) -> String? {
        guard let label = listedLabel(for: book, hidden: hidden, locale: locale) else { return nil }
        if !hidden, case .current = book.location { return Localizer(locale: locale)("Personal") }
        return label
    }

    static func spaceName(
        _ book: NativeLocalBook, labels: NativeLocalBookLabels?, hidden: Bool, locale: Locale
    ) -> String {
        if case .current = book.location { return Localizer(locale: locale)("Personal") }
        return labels?.listedLabel(for: book, hidden: hidden, locale: locale)
            ?? Localizer(locale: locale)("Unavailable")
    }
}
