public import Foundation
public import VeyrandiApplication
public import VeyrandiCore

/// Checked presentation context. This value grants no financial access or execution authority.
public struct NativeAcceptedSpaceLabel: Hashable, Sendable {
    public let spaceID: SpaceID
    public let storeID: UUID
    public let principal: EntityID<LocalIdentity>
    public let originalName: String
    public let ordinal: Int
    public let isPersonal: Bool

    public init(registry: NativeLocalRegistryRead, source: FinancialEngineRead) throws {
        guard registry.selectedSpaceID == source.basis.spaceID,
            registry.basis.principal == source.basis.principal,
            Set(registry.books.map(\.spaceID)).count == registry.books.count,
            Set(registry.books.map(\.storeID)).count == registry.books.count,
            let index = registry.books.firstIndex(where: { $0.spaceID == source.basis.spaceID }),
            registry.books[index].storeID == source.basis.storeID
        else { throw DomainValidationError.scopeMismatch }
        let descriptor = registry.books[index]
        spaceID = descriptor.spaceID; storeID = descriptor.storeID; principal = source.basis.principal
        originalName = descriptor.name; ordinal = index + 1
        if case .current = descriptor.location { isPersonal = true } else { isPersonal = false }
    }

    public func name(hidden: Bool, locale: Locale) -> String {
        let localizer = Localizer(locale: locale)
        if isPersonal { return localizer("Personal") }
        return hidden ? localizer("Local space \(ordinal)") : originalName
    }

    public func monogram(hidden: Bool, locale: Locale) -> String {
        hidden && !isPersonal ? String(ordinal) : String(name(hidden: hidden, locale: locale).prefix(1))
    }
}
