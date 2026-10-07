import Foundation
import Testing
import VeyrandiCore

@Suite("Transfer records")
struct TransferRecordsTests {
    @Test("A manifest includes attachments exactly when it lists the attachments family")
    func attachmentsFlag() throws {
        let space = SpaceID()
        for family in RecordFamily.allCases {
            let manifest = try CoverageManifest(spaces: [space], families: [family])
            #expect(manifest.includesAttachments == (family == .attachments), "\(family)")
        }
        let both = try CoverageManifest(spaces: [space], families: [.ledger, .attachments])
        #expect(both.includesAttachments)
    }

    @Test("Drafts are a subset of source evidence, so the draft flag needs that family")
    func draftsFlag() throws {
        let space = SpaceID()
        let manifest = try CoverageManifest(
            spaces: [space], families: [.sourceEvidence, .ledger], includesDrafts: true)
        #expect(manifest.includesDrafts)
        #expect(try !CoverageManifest(spaces: [space], families: [.sourceEvidence]).includesDrafts)
        #expect(throws: DomainValidationError.self) {
            try CoverageManifest(spaces: [space], families: [.ledger, .attachments], includesDrafts: true)
        }
    }
}
