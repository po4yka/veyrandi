import Foundation
import Testing
import VeyrandiCore

@Suite("Ledger evidence records")
struct LedgerEvidenceTests {
    private let observedAt = Date(timeIntervalSince1970: 100)

    private func observation(
        amount: String? = "10", observedAt: Date? = nil, provenance: String = "Synthetic bank observation"
    ) throws -> EvidenceObservation {
        try EvidenceObservation(
            status: .pending, amount: amount.map { try Money($0, currency: .eur) },
            observedAt: observedAt ?? self.observedAt, provenance: provenance)
    }

    @Test("Evidence observations need provenance, entry precision and a finite time")
    func observationValidation() throws {
        #expect(throws: DomainValidationError.invalidValue("evidence provenance")) {
            try observation(provenance: "   ")
        }
        #expect(throws: DomainValidationError.precisionLoss) { try observation(amount: "10.005") }
        #expect(throws: DomainValidationError.invalidValue("observation time")) {
            try observation(observedAt: Date(timeIntervalSinceReferenceDate: .infinity))
        }
        #expect(throws: DomainValidationError.invalidValue("observation time")) {
            try observation(observedAt: Date(timeIntervalSinceReferenceDate: .nan))
        }
        _ = try observation()
        _ = try observation(amount: nil)
    }

    @Test("External identities reject blank text and treat a blank revision as none")
    func identityValidation() throws {
        for (source, account, external) in [("  ", "card", "1"), ("bank", "\n", "1"), ("bank", "card", " \t")] {
            #expect(throws: DomainValidationError.invalidValue("external evidence identity")) {
                try ExternalEvidenceIdentity(sourceID: source, sourceAccountID: account, externalID: external)
            }
        }
        let blank = try ExternalEvidenceIdentity(
            sourceID: "bank", sourceAccountID: "card", externalID: "1", externalRevision: "  ")
        let none = try ExternalEvidenceIdentity(sourceID: "bank", sourceAccountID: "card", externalID: "1")
        #expect(blank == none)
        #expect(blank.externalRevision == nil)
    }

    @Test("Manual evidence has no external identity and bank evidence may have none")
    func kindAndIdentity() throws {
        let fixture = try LedgerFixture()
        let identity = try ExternalEvidenceIdentity(sourceID: "bank", sourceAccountID: "card", externalID: "1")
        #expect(throws: DomainValidationError.invalidValue("manual evidence identity")) {
            try SourceEvidence(
                metadata: fixture.metadata, kind: .manual, externalIdentity: identity, observation: observation())
        }
        _ = try SourceEvidence(metadata: fixture.metadata, kind: .manual, observation: observation())
        _ = try SourceEvidence(metadata: fixture.metadata, kind: .bank, observation: observation())
        _ = try SourceEvidence(
            metadata: fixture.metadata, kind: .bank, externalIdentity: identity, observation: observation())
    }

    @Test("A tag link is unique and not repeated by an inherited level")
    func tagLinksAreUniqueAcrossLevels() throws {
        let fixture = try LedgerFixture()
        let space = fixture.metadata.spaceID
        let amount = try Money("100", currency: .eur)
        let first = try EventComponent(metadata: fixture.metadata, purpose: .expense, amount: amount)
        let second = try EventComponent(metadata: fixture.metadata, purpose: .expense, amount: amount)
        let firstRef = ScopedReference<EventComponent>(spaceID: space, id: first.id)
        let secondRef = ScopedReference<EventComponent>(spaceID: space, id: second.id)
        let movements = try [first, second].map {
            try AccountMovement(
                metadata: fixture.metadata, component: .init(spaceID: space, id: $0.id), unit: fixture.unit,
                amount: amount.negated())
        }
        let split = try ClassificationSplit(metadata: fixture.metadata, component: firstRef, amount: amount)
        let event = try LedgerEvent(
            metadata: fixture.metadata,
            dates: .init(
                financialDate: FinancialDate(year: 2026, month: 10, day: 3),
                recordedAt: Date(timeIntervalSince1970: 0)),
            content: .init(components: [first, second], movements: movements, classifications: [split]))
        let eventRef = ScopedReference<LedgerEvent>(spaceID: space, id: event.id)
        let splitRef = ScopedReference<ClassificationSplit>(spaceID: space, id: split.id)
        let tag = ScopedReference<VeyrandiCore.Tag>(spaceID: space, id: .init())

        func validate(_ targets: [ClassificationTarget]) throws {
            try TagLink.validateUnique(targets.map { try TagLink(target: $0, tag: tag) }, events: [event])
        }
        #expect(throws: DomainValidationError.invalidValue("duplicate tag link")) {
            try validate([.component(firstRef), .component(firstRef)])
        }
        #expect(throws: DomainValidationError.invalidValue("inherited tag link")) {
            try validate([.event(eventRef), .component(firstRef)])
        }
        #expect(throws: DomainValidationError.invalidValue("inherited tag link")) {
            try validate([.split(splitRef), .component(firstRef)])
        }
        #expect(throws: DomainValidationError.invalidValue("inherited tag link")) {
            try validate([.split(splitRef), .event(eventRef)])
        }
        try validate([.component(firstRef), .component(secondRef)])
        try validate([.split(splitRef), .component(secondRef)])
        let other = ScopedReference<VeyrandiCore.Tag>(spaceID: space, id: .init())
        try TagLink.validateUnique(
            [
                TagLink(target: .event(eventRef), tag: tag),
                TagLink(target: .component(firstRef), tag: other),
            ], events: [event])
    }

    @Test("An evidence triple and an attachment pair are linked once")
    func evidenceAndAttachmentLinksAreUnique() throws {
        let space = SpaceID()
        let target = ClassificationTarget.event(.init(spaceID: space, id: .init()))
        let evidence = ScopedReference<SourceEvidence>(spaceID: space, id: .init())
        let original = try EvidenceLink(evidence: evidence, target: target, relation: .original)
        let supporting = try EvidenceLink(evidence: evidence, target: target, relation: .supporting)
        try EvidenceLink.validateUnique([original, supporting])
        #expect(throws: DomainValidationError.invalidValue("duplicate evidence link")) {
            try EvidenceLink.validateUnique([original, supporting, original])
        }
        let attachment = ScopedReference<VeyrandiCore.Attachment>(spaceID: space, id: .init())
        let link = try AttachmentLink(attachment: attachment, target: target)
        let elsewhere = try AttachmentLink(
            attachment: attachment, target: .event(.init(spaceID: space, id: .init())))
        try AttachmentLink.validateUnique([link, elsewhere])
        #expect(throws: DomainValidationError.invalidValue("duplicate attachment link")) {
            try AttachmentLink.validateUnique([link, elsewhere, link])
        }
    }

    @Test("Attachment descriptors accept opaque references, media types and SHA-256 hex only")
    func attachmentDescriptorValidation() throws {
        let checksum = String(repeating: "a1", count: 32)
        func descriptor(
            reference: String = UUID().uuidString, type: String = "application/pdf", bytes: UInt64 = 1,
            checksum: String = checksum, retention: AttachmentRetention = .retained
        ) throws -> AttachmentDescriptor {
            try AttachmentDescriptor(
                blobReference: reference, contentType: type, byteCount: bytes, checksum: checksum,
                retention: retention)
        }
        let invalid = DomainValidationError.invalidValue("attachment descriptor")
        for reference in ["../secret", "a/b", "", String(repeating: "a", count: 129), " a", "a.b"] {
            #expect(throws: invalid) { try descriptor(reference: reference) }
        }
        for type in ["pdf", "Image/PNG", "", "application/", "/pdf", "a/b/c", "application/ pdf"] {
            #expect(throws: invalid) { try descriptor(type: type) }
        }
        for bad in [
            String(repeating: "a", count: 63), String(repeating: "A", count: 64), String(repeating: " ", count: 64),
            "", String(repeating: "g", count: 64),
        ] {
            #expect(throws: invalid) { try descriptor(checksum: bad) }
        }
        #expect(throws: invalid) { try descriptor(bytes: 0) }
        #expect(throws: invalid) {
            try descriptor(retention: .expiresAt(Date(timeIntervalSinceReferenceDate: .infinity)))
        }
        #expect(throws: invalid) {
            try descriptor(retention: .expiresAt(Date(timeIntervalSinceReferenceDate: .nan)))
        }
        _ = try descriptor()
        _ = try descriptor(reference: String(repeating: "a", count: 128), type: "image/svg+xml")
        _ = try descriptor(retention: .expiresAt(Date(timeIntervalSince1970: 1000)))
        _ = try descriptor(retention: .removed)
    }
}
