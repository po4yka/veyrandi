extension LedgerRestoreMapper {
    func tag(_ value: Tag) throws -> Tag {
        try .init(id: id(value.id), metadata: metadata(value.metadata), name: value.name)
    }
}
