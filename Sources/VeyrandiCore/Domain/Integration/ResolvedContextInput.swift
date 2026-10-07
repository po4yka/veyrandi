/// The caller classifies disclosed fields. This record binds that classification to resolved inputs.
public struct ResolvedContextInput: Hashable, Sendable {
    public let snapshot: CalculationSnapshot
    public let disclosure: AnalysisScope

    public init(snapshot: CalculationSnapshot, disclosure: AnalysisScope) throws {
        guard disclosure.spaces.contains(snapshot.metadata.spaceID) else { throw DomainValidationError.scopeMismatch }
        let capturedInputs = snapshot.basis.inputs
        let references =
            snapshot.inputs.map(\.reference) + snapshot.definition.query.selection
            + capturedInputs.flatMap { $0.dependencies }
        for reference in references {
            guard disclosure.spaces.contains(reference.spaceID) else { throw DomainValidationError.scopeMismatch }
        }
        let privateDocuments =
            references.contains { $0.isTarget(Attachment.self) }
            || capturedInputs.contains { $0.disclosure.includesPrivateDocuments }
        guard !privateDocuments || disclosure.domains.contains(.attachments) else {
            throw DomainValidationError.scopeMismatch
        }
        let capturedDomains = capturedInputs.reduce(into: Set<FinancialDomain>()) {
            $0.formUnion($1.disclosure.domains)
        }
        let actualBasis = try AnalysisScope(
            spaces: [snapshot.metadata.spaceID], domains: disclosure.domains.union(capturedDomains),
            period: snapshot.definition.query.dates.period, includesPrivateDocuments: privateDocuments)
        guard actualBasis.isContained(in: disclosure) else { throw DomainValidationError.scopeMismatch }
        self.snapshot = snapshot
        self.disclosure = disclosure
    }
}
