public struct EvidenceStableIdentity: Hashable, Sendable {
    public let sourceID: String
    public let sourceAccountID: String
    public let externalID: String
    public init(_ identity: ExternalEvidenceIdentity) {
        sourceID = identity.sourceID
        sourceAccountID = identity.sourceAccountID
        externalID = identity.externalID
    }
}

public struct EvidenceIdentityGroup: Hashable, Sendable {
    public let identity: EvidenceStableIdentity
    /// Observations ordered by instant, then external revision, then id; the latest observation is last.
    public let observations: [SourceEvidence]
    /// True when the observations carry more than one amount or financial date. This flags the data only;
    /// recorded decisions never clear it.
    public let requiresReview: Bool
}

public struct EvidenceMatchingRecords: Hashable, Sendable {
    public let evidence: [SourceEvidence]
    public let merchantLabels: [EntityID<SourceEvidence>: String]
    public let decisions: [MatchDecision]
    public let correctionLinks: [EvidenceLink]
    public init(
        evidence: [SourceEvidence], merchantLabels: [EntityID<SourceEvidence>: String] = [:],
        decisions: [MatchDecision] = [], correctionLinks: [EvidenceLink] = []
    ) {
        self.evidence = evidence
        self.merchantLabels = merchantLabels
        self.decisions = decisions
        self.correctionLinks = correctionLinks
    }
}

public enum EvidenceCandidateBasis: Hashable, Sendable { case stableIdentity, amountAndDate, amountDateAndMerchant }

public struct EvidenceMatchCandidate: Hashable, Sendable {
    public let first: ScopedReference<SourceEvidence>
    public let second: ScopedReference<SourceEvidence>
    public let basis: EvidenceCandidateBasis
}

public struct EvidenceMatchingResult: Hashable, Sendable {
    public let records: EvidenceMatchingRecords
    public let identityGroups: [EvidenceIdentityGroup]
    public let candidates: [EvidenceMatchCandidate]
}

struct EvidenceFingerprint: Hashable {
    let amount: Money
    let date: FinancialDate
}
