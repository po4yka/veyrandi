public import VeyrandiCore

public struct NativeDataSnapshotSourceResolver: Sendable {
    private let books: [NativeLocalBook]
    private let open: @Sendable (NativeLocalBook) async throws -> NativeDataSnapshotBookSource
    public init(
        books: [NativeLocalBook],
        open: @escaping @Sendable (NativeLocalBook) async throws -> NativeDataSnapshotBookSource
    ) throws {
        guard Set(books.map(\.spaceID)).count == books.count, Set(books.map(\.storeID)).count == books.count else {
            throw DomainValidationError.invalidValue("duplicate snapshot source")
        }
        self.books = books; self.open = open
    }
    public func source(spaceID: SpaceID) async throws -> NativeDataSnapshotBookSource {
        try Task.checkCancellation()
        guard let descriptor = books.first(where: { $0.spaceID == spaceID }) else {
            throw DomainValidationError.scopeMismatch
        }
        let source = try await open(descriptor)
        try Task.checkCancellation()
        guard source.spaceID == spaceID else { throw DomainValidationError.scopeMismatch }
        return source
    }
}
