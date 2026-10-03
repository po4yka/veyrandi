import CostOfLifeCore
import Foundation
import Testing

struct RecordMetadataTests {
    @Test("Trash timestamps cannot precede creation")
    func rejectsImpossibleRemoval() throws {
        let created = Date(timeIntervalSinceReferenceDate: 100)
        #expect(throws: DomainValidationError.self) {
            try RecordMetadata(
                spaceID: .init(), createdAt: created, state: .trashed(removedAt: created.addingTimeInterval(-1)))
        }
    }
}
