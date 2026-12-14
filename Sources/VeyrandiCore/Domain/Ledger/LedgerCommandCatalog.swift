import Foundation

extension LedgerCommandWorkingRead {
    mutating func updateTag(_ value: Tag, at instant: Date) throws {
        let old = tags.first { $0.id == value.id }
        let metadata = try revisionRules.rebasedMetadata(value.metadata, previous: old?.metadata, at: instant)
        tags.upsert(try Tag(id: value.id, metadata: metadata, name: value.name), id: \.id)
    }

    mutating func updatePlace(_ value: Place, at instant: Date) throws {
        let old = places.first { $0.id == value.id }
        let metadata = try revisionRules.rebasedMetadata(value.metadata, previous: old?.metadata, at: instant)
        places.upsert(
            try Place(
                id: value.id, metadata: metadata, name: value.name, location: value.location, address: value.address),
            id: \.id)
    }

    mutating func reorderCategories(_ ids: [EntityID<Category>], at instant: Date) throws {
        guard !ids.isEmpty, ids.count == categories.count, Set(ids) == Set(categories.map(\.id)) else {
            throw DomainValidationError.invalidValue("category order")
        }
        let lookup = Dictionary(uniqueKeysWithValues: categories.map { ($0.id, $0) })
        categories = try ids.map { id in
            guard let value = lookup[id] else { throw DomainValidationError.missingReference("ordered category") }
            return try Category(
                id: id, metadata: revisionRules.rebasedMetadata(value.metadata, previous: value.metadata, at: instant),
                name: value.name, parent: value.parent, applicability: value.applicability, icon: value.icon,
                color: value.color)
        }
    }
}

extension LedgerCommandWorkingRead {
    mutating func reorderAccounts(_ ids: [EntityID<Account>], at instant: Date) throws {
        guard !ids.isEmpty, ids.count == accounts.count, Set(ids) == Set(accounts.map(\.id)) else {
            throw DomainValidationError.invalidValue("account order")
        }
        let lookup = Dictionary(uniqueKeysWithValues: accounts.map { ($0.id, $0) })
        accounts = try ids.map { id in
            guard let value = lookup[id] else { throw DomainValidationError.missingReference("ordered account") }
            return try Account(
                id: id, metadata: revisionRules.rebasedMetadata(value.metadata, previous: value.metadata, at: instant),
                name: value.name, type: value.type, inclusion: value.inclusion, expiry: value.expiry)
        }
    }
}

extension LedgerCommandOperation {
    func requireCatalogSpace(_ spaceID: SpaceID) throws {
        switch self {
        case .category(let value): try value.metadata.require(spaceID: spaceID)
        case .tag(let value): try value.metadata.require(spaceID: spaceID)
        case .place(let value): try value.metadata.require(spaceID: spaceID)
        case .rule(let value): try value.metadata.require(spaceID: spaceID)
        case .template(let value): try value.metadata.require(spaceID: spaceID)
        case .counterparty(let value): try value.metadata.require(spaceID: spaceID)
        default: throw DomainValidationError.invalidValue("catalog command")
        }
    }
}
