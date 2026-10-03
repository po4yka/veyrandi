/// The caller classifies disclosed fields. This record binds that classification to resolved inputs.
public struct ResolvedContextInput: Hashable, Sendable {
    public let snapshot: CalculationSnapshot
    public let disclosure: AnalysisScope

    public init(snapshot: CalculationSnapshot, disclosure: AnalysisScope) throws {
        guard disclosure.spaces.contains(snapshot.metadata.spaceID) else { throw DomainValidationError.scopeMismatch }
        let references = snapshot.inputs.map(\.reference) + snapshot.definition.query.selection
        for reference in references {
            guard disclosure.spaces.contains(reference.spaceID) else { throw DomainValidationError.scopeMismatch }
        }
        let privateDocuments = references.contains { $0.isTarget(Attachment.self) }
        let actualBasis = try AnalysisScope(
            spaces: [snapshot.metadata.spaceID], domains: disclosure.domains,
            period: snapshot.definition.query.dates.period, includesPrivateDocuments: privateDocuments)
        guard actualBasis.isContained(in: disclosure),
            !privateDocuments || disclosure.domains.contains(.attachments)
        else { throw DomainValidationError.scopeMismatch }
        self.snapshot = snapshot
        self.disclosure = disclosure
    }
}
