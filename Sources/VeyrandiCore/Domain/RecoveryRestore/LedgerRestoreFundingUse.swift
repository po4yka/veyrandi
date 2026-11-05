extension LedgerRestoreMapper {
    func reassignment(_ value: FundingReassignment) throws -> FundingReassignment {
        try .init(use: id(value.use), destination: id(value.destination))
    }
    func use(_ value: FundingUse) throws -> FundingUse {
        let kind: FundingUseKind
        switch value.kind {
        case .consumed(let actual): kind = .consumed(try reference(actual))
        case .released(let confirmed): kind = .released(confirmedProtectedRelease: confirmed)
        case .reassigned(let target, let confirmed):
            kind = .reassigned(try reference(target), confirmedProtectedRelease: confirmed)
        }
        return try .init(
            id: id(value.id), metadata: metadata(value.metadata), allocation: reference(value.allocation),
            money: value.money, kind: kind)
    }
}
