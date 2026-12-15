import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeLocalRestoreSource {
    let review: NativeReviewedLocalRestore
    let url: URL?
    private let root: URL
    private let owner: LocalIdentity

    init(_ review: NativeReviewedLocalRestore, root: URL, owner: LocalIdentity) throws {
        self.review = review
        self.root = root
        self.owner = owner
        switch review.authority {
        case .emptyRegistry, .unopenedBook: url = nil
        case .selectedBook(let source):
            guard let book = review.registry.books.first(where: { $0.spaceID == source.spaceID }) else {
                throw DomainValidationError.scopeMismatch
            }
            url = book.ledgerURL(in: root)
        }
    }

    var unopenedSpaceID: SpaceID? {
        guard case .unopenedBook = review.authority else { return nil }
        return review.registry.selectedSpaceID
    }

    func requireRegistry(_ current: NativeLocalRegistryContents) throws {
        guard current.read.basis.storeID == review.registry.basis.storeID,
            current.read.basis.principal == review.registry.basis.principal,
            !current.retiredRestores.contains(where: { $0.operationID == review.operationID })
        else { throw DomainValidationError.conflict }
    }

    func matches(_ current: NativeLocalRegistryRead) throws -> Bool {
        switch review.authority {
        case .selectedBook(let expected):
            return try read(current, expected: expected) == expected
        case .emptyRegistry(let expected):
            guard url == nil, current.basis.storeID == expected.storeID, current.basis.principal == expected.principal
            else { throw DomainValidationError.conflict }
            return current.basis == expected && current.books.isEmpty && current.selectedSpaceID == nil
        case .unopenedBook(let expected):
            guard current.basis.storeID == expected.storeID, current.basis.principal == expected.principal
            else { throw DomainValidationError.conflict }
            return current.basis == expected
        }
    }

    func requireRecovery(_ current: NativeLocalRegistryRead, expected: NativeLocalRegistryBasis) throws {
        guard current.basis == expected, expected.storeID == review.registry.basis.storeID,
            expected.principal == review.registry.basis.principal, expected.revision >= review.registry.basis.revision,
            expected != review.registry.basis || current == review.registry
        else { throw DomainValidationError.conflict }
        switch review.authority {
        case .selectedBook(let basis):
            guard try read(current, expected: basis).storeGeneration >= basis.storeGeneration else {
                throw DomainValidationError.conflict
            }
        case .emptyRegistry, .unopenedBook:
            _ = try matches(current)
        }
    }

    private func read(
        _ current: NativeLocalRegistryRead, expected: CalculationReadBasis
    ) throws -> CalculationReadBasis {
        guard let url,
            current.books.contains(where: {
                $0.spaceID == expected.spaceID && $0.storeID == expected.storeID && $0.ledgerURL(in: root) == url
            })
        else { throw DomainValidationError.conflict }
        let basis = try NativeLocalDataDisk.read(url: url, spaceID: expected.spaceID, owner: owner).basis
        guard basis.storeID == expected.storeID, basis.principal == expected.principal,
            basis.accessRevision == expected.accessRevision
        else { throw DomainValidationError.conflict }
        return basis
    }
}
