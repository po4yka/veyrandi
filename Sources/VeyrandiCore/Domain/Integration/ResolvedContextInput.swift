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
        // The computed basis below names only the snapshot space, so a reference elsewhere would leave it uncovered.
        for reference in references { try reference.require(spaceID: snapshot.metadata.spaceID) }
        if let period = disclosure.period {
            // The query period alone does not bound the retained values: an input can lie outside it.
            let basis = snapshot.definition.query.dates.dateBasis
            for input in capturedInputs {
                let dates = [
                    CalculationDateValidation.selectedDate(input.dates, basis: basis), input.dates?.financialDate,
                ]
                for date in dates.compactMap({ $0 }) where !period.contains(date) {
                    throw DomainValidationError.scopeMismatch
                }
            }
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
