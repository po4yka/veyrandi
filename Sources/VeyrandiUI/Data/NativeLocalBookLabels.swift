public import Foundation
public import VeyrandiApplication
public import VeyrandiCore

/// Presentation only. The caller supplies the complete registry order, never a selected subset.
public struct NativeLocalBookLabels: Sendable {
    private let books: [NativeLocalBook]
    private let indices: [SpaceID: Int]

    public init(fullRegistryBooks: [NativeLocalBook]) throws {
        guard Set(fullRegistryBooks.map(\.spaceID)).count == fullRegistryBooks.count,
            Set(fullRegistryBooks.map(\.storeID)).count == fullRegistryBooks.count,
            Set(fullRegistryBooks.map(\.location)).count == fullRegistryBooks.count
        else { throw DomainValidationError.invalidValue("local book label descriptors") }
        books = fullRegistryBooks
        indices = Dictionary(
            uniqueKeysWithValues: fullRegistryBooks.enumerated().map { ($0.element.spaceID, $0.offset) })
    }
    public func label(for book: NativeLocalBook, hidden: Bool, locale: Locale) throws -> String {
        guard let index = indices[book.spaceID], books[index] == book else { throw DomainValidationError.conflict }
        return hidden ? Self.ordinal(index, locale: locale) : book.name
    }
    public func label(spaceID: SpaceID, hidden: Bool, locale: Locale) throws -> String {
        guard let index = indices[spaceID] else { throw DomainValidationError.conflict }
        return hidden ? Self.ordinal(index, locale: locale) : books[index].name
    }
    public static func originalScopeLabel(
        spaceID: SpaceID, orderedSpaceIDs: [SpaceID], locale: Locale
    ) throws -> String {
        guard Set(orderedSpaceIDs).count == orderedSpaceIDs.count else {
            throw DomainValidationError.invalidValue("original file source order")
        }
        guard let index = orderedSpaceIDs.firstIndex(of: spaceID) else { throw DomainValidationError.conflict }
        return ordinal(index, locale: locale)
    }
    private static func ordinal(_ index: Int, locale: Locale) -> String {
        Localizer(locale: locale)("Local space \(index + 1)")
    }
}
