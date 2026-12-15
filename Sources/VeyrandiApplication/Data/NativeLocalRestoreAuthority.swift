public import VeyrandiCore

public enum NativeLocalRestoreAuthority: Hashable, Sendable {
    case selectedBook(CalculationReadBasis)
    case emptyRegistry(NativeLocalRegistryBasis)
    case unopenedBook(NativeLocalRegistryBasis)

    func require(registry: NativeLocalRegistryRead) throws {
        switch self {
        case .selectedBook(let source):
            guard registry.selectedSpaceID == source.spaceID, registry.basis.principal == source.principal,
                registry.books.contains(where: { $0.spaceID == source.spaceID && $0.storeID == source.storeID })
            else { throw DomainValidationError.scopeMismatch }
        case .emptyRegistry(let basis):
            guard registry.basis == basis, registry.books.isEmpty, registry.selectedSpaceID == nil else {
                throw DomainValidationError.scopeMismatch
            }
        case .unopenedBook(let basis):
            guard registry.basis == basis, registry.selectedSpaceID != nil else {
                throw DomainValidationError.scopeMismatch
            }
        }
    }
}
