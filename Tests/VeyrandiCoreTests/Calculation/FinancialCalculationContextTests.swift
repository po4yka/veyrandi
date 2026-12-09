import Foundation
import Testing

@testable import VeyrandiCore

struct FinancialCalculationContextTests {
    private let fixture: CalculationFixture

    init() throws { fixture = try CalculationFixture() }

    private func rate(_ number: Int, _ value: String) throws -> ExchangeRateBasis {
        let text = "00000000-0000-0000-0000-" + String(format: "%012d", number)
        return try ExchangeRateBasis(
            id: EntityID(try #require(UUID(uuidString: text))), pair: CurrencyPair(source: .usd, destination: .eur),
            rate: ExactDecimal(value), provenance: RateProvenance(source: "ECB", date: fixture.day))
    }

    private func context(
        rates: [ExchangeRateBasis] = [], inputs: [CalculationInputRevision] = []
    ) throws -> FinancialCalculationContext {
        try FinancialCalculationContext(
            basis: fixture.readBasis, cutoff: fixture.day, reportingCurrency: .eur, rates: rates, inputs: inputs)
    }

    private func record(
        _ reference: EntityPointer, fields: [String]
    ) throws -> CalculationInputRevision {
        CalculationInputRevision(
            reference: reference, revision: .initial,
            values: try fields.map { .money(name: $0, value: try Money("1", currency: .eur)) })
    }

    private func pointer() -> EntityPointer {
        EntityPointer(ScopedReference<LedgerEvent>(spaceID: fixture.space, id: EntityID()))
    }

    @Test func ratesInOppositeOrderGiveEqualContextsAndMerge() throws {
        let first = try rate(1, "0.9")
        let second = try rate(2, "0.9")
        let forward = try context(rates: [first, second])
        let backward = try context(rates: [second, first])
        #expect(forward == backward)
        #expect(forward.hashValue == backward.hashValue)
        #expect(forward.rates.map(\.id) == [first.id, second.id])
        #expect(try PlanningEngineCapture.merge(forward, backward) == forward)
    }

    @Test func capturedFieldsAreSortedByNameWhetherCapturedOnceOrTwice() throws {
        let reference = pointer()
        let once = try context().capturing([try record(reference, fields: ["b", "a"])])
        #expect(once.inputs.first?.values.map(\.fieldName) == ["a", "b"])
        let twice = try context().capturing([try record(reference, fields: ["b"])])
            .capturing([try record(reference, fields: ["a"])])
        #expect(once == twice)
    }

    @Test func mergeDoesNotDependOnTheOrderOfItsOperands() throws {
        let reference = pointer()
        let left = try context().capturing([try record(reference, fields: ["b", "a"])])
        let right = try context().capturing([try record(reference, fields: ["c"])])
        #expect(try PlanningEngineCapture.merge(left, right) == PlanningEngineCapture.merge(right, left))
    }

    @Test func aCaptureRejectsMetadataFromAnotherSpace() throws {
        let reference = ScopedReference<LedgerEvent>(spaceID: fixture.space, id: EntityID())
        let foreign = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        #expect(throws: DomainValidationError.scopeMismatch) {
            try FinancialInputCapture.record(reference, metadata: foreign)
        }
    }

    @Test func aCaptureKeepsMatchingActiveAndTrashedRecords() throws {
        let reference = ScopedReference<LedgerEvent>(spaceID: fixture.space, id: EntityID())
        let active = try RecordMetadata(spaceID: fixture.space, createdAt: Date(timeIntervalSince1970: 0))
        let trashed = try RecordMetadata.fixture(
            spaceID: fixture.space, createdAt: Date(timeIntervalSince1970: 0),
            state: .trashed(removedAt: Date(timeIntervalSince1970: 10)))
        for metadata in [active, trashed] {
            let capture = try FinancialInputCapture.record(reference, metadata: metadata)
            #expect(capture.reference == EntityPointer(reference))
            #expect(capture.revision == metadata.revision)
        }
    }
}
