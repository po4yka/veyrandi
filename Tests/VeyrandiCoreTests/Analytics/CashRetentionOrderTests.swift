import Foundation
import Testing
import VeyrandiCore

struct CashRetentionOrderTests {
    private let low = UUID(uuidString: "00000000-0000-0000-0000-000000000001") ?? UUID()
    private let high = UUID(uuidString: "FFFFFFFF-0000-0000-0000-000000000001") ?? UUID()

    @Test func aSpendEnteredBeforeTheSameDayReceiptIsStillFundedByIt() throws {
        var book = try CashRetentionBook()
        let unit = try book.addUnit()
        // The spend was recorded first and its identifiers sort first.
        let spend = try book.event(.expense, "-60", unit: unit, day: 5, recorded: 1, id: low, movementID: low)
        let income = try book.event(.income, "100", unit: unit, day: 5, recorded: 2, id: high, movementID: high)
        for events in [[spend, income], [income, spend]] {
            book.events = events
            let result = try book.evaluate(window: 0...10)
            let summary = try #require(result.value?.summaries.first)
            #expect(try summary.knownConsumed.value == .decimal("60"))
            #expect(try summary.unknownConsumed.value == .decimal("0"))
            #expect(try summary.weightedAgeDays == .decimal("0"))
            #expect(try summary.retained.value == .decimal("40"))
            #expect(result.gaps.isEmpty)
        }
    }

    @Test func equalRecordedTimesOrderByIdentifierBytesNotEntryOrder() throws {
        var book = try CashRetentionBook()
        let unit = try book.addUnit()
        let spend = try book.event(.expense, "-60", unit: unit, day: 5, recorded: 1, id: low, movementID: low)
        let income = try book.event(.income, "100", unit: unit, day: 5, recorded: 1, id: high, movementID: high)
        book.events = [spend, income]
        let forward = try book.evaluate(window: 0...10)
        book.events = [income, spend]
        let backward = try book.evaluate(window: 0...10)
        #expect(forward.value?.summaries == backward.value?.summaries)
        #expect(forward.value?.consumed == backward.value?.consumed)
        #expect(try forward.value?.summaries.first?.unknownConsumed.value == .decimal("0"))
        #expect(forward.gaps.isEmpty)
    }

    @Test func aSameDayTransferSitsBetweenTheReceiptAndTheSpendOnTheDestination() throws {
        var book = try CashRetentionBook()
        let source = try book.addUnit()
        let destination = try book.addUnit()
        let spend = try book.event(.expense, "-60", unit: destination, day: 5, recorded: 1)
        let move = try book.transfer(
            [(source, "-100", UUID()), (destination, "100", UUID())], day: 5, recorded: 2)
        let income = try book.event(.income, "100", unit: source, day: 5, recorded: 3)
        book.events = [spend, move, income]
        let result = try book.evaluate(window: 0...10)
        let summary = try #require(result.value?.summaries.first)
        #expect(try summary.weightedAgeDays == .decimal("0"))
        #expect(try summary.unknownConsumed.value == .decimal("0"))
        #expect(try summary.retained.value == .decimal("40"))
        #expect(result.gaps.isEmpty)
    }

    @Test func manySameDayReceiptsGiveTheSameResultFromAnyInputOrder() throws {
        var book = try CashRetentionBook()
        let unit = try book.addUnit()
        var events = try (0..<5000).map { _ in try book.event(.income, "1", unit: unit, day: 5, recorded: 1) }
        events.append(try book.event(.expense, "-2500", unit: unit, day: 5, recorded: 1))
        book.events = events
        let forward = try book.evaluate(window: 0...10)
        book.events = events.reversed()
        let backward = try book.evaluate(window: 0...10)
        #expect(forward.value?.consumed == backward.value?.consumed)
        #expect(forward.value?.remaining == backward.value?.remaining)
        #expect(try forward.value?.summaries.first?.knownConsumed.value == .decimal("2500"))
        #expect(try forward.value?.summaries.first?.retained.value == .decimal("2500"))
    }
}
