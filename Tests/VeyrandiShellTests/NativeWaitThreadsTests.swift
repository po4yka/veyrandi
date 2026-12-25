#if os(iOS)
    import Foundation
    import Testing
    import VeyrandiApplication
    import VeyrandiCore

    @testable import VeyrandiUI

    struct NativeWaitThreadsTests {
        private let start = Date(timeIntervalSince1970: 1_800_000_000)

        private func day(_ count: Double) -> Date { start.addingTimeInterval(count * 86_400) }

        private func wait(_ name: String, days: Int) throws -> NativePurchaseWait {
            try NativePurchaseWait(
                name: name, price: Money("80", currency: Currency(code: "EUR")),
                startedAt: start, tierDays: days, timeZoneIdentifier: "UTC")
        }

        private func lanes(_ weave: NativeWaitThreads) -> [UUID: Int] {
            Dictionary(uniqueKeysWithValues: weave.threads.map { ($0.id, $0.lane) })
        }

        @Test func aThreadGrowsWithTheShareOfTheWaitThatPassed() throws {
            var bike = try wait("Bike", days: 10)
            #expect(NativeWaitThread(bike, now: start)?.passed == 0)
            #expect(NativeWaitThread(bike, now: day(4))?.passed == 0.4)
            #expect(NativeWaitThread(bike, now: day(9.999))?.passed == 0.99, "Only an ended wait reaches the decision.")
            #expect(NativeWaitThread(bike, now: day(30))?.passed == 1)
            try bike.extend(days: 10)
            #expect(NativeWaitThread(bike, now: day(10))?.passed == 0.5)
            try bike.decide(.skipped, desire: nil, at: day(5))
            #expect(NativeWaitThread(bike, now: day(30))?.passed == 0.25, "A decision stops the time.")
            #expect(NativeWaitThread(try wait("Pen", days: 0), now: start)?.passed == 1)
        }

        @Test func aDecidedThreadLeavesItsLaneAndTheOthersStay() throws {
            var waits = try [wait("Lamp", days: 2), wait("Desk", days: 4), wait("Bike", days: 6)]
            let first = NativeWaitThreads(waits: waits, now: start)
            #expect(waits.map { lanes(first)[$0.id] } == [1, 3, 5], "The wait that ends first is at the start.")
            try waits[1].decide(.skipped, desire: nil, at: day(1))
            let second = NativeWaitThreads(waits: waits, now: day(1), after: first)
            #expect(lanes(second) == lanes(first))
            #expect(second.threads.filter(\.decided).map(\.id) == [waits[1].id])
        }

        @Test func aNewThreadTakesAFreeLaneAndADecidedThreadMovesTheOneInItsPlace() throws {
            var waits = try [wait("Lamp", days: 2)]
            let first = NativeWaitThreads(waits: waits, now: start)
            try waits[0].decide(.bought(event: nil), desire: nil, at: day(1))
            waits.append(try wait("Desk", days: 4))
            let second = NativeWaitThreads(waits: waits, now: day(1), after: first)
            #expect(lanes(second) == [waits[0].id: 3, waits[1].id: 3])
            waits.append(try wait("Bike", days: 6))
            let third = NativeWaitThreads(waits: waits, now: day(1), after: second)
            #expect(lanes(third)[waits[2].id] == 2)
            try waits[1].decide(.skipped, desire: nil, at: day(2))
            let fourth = NativeWaitThreads(waits: waits, now: day(2), after: third)
            #expect(lanes(fourth)[waits[1].id] == 3)
            #expect(lanes(fourth)[waits[0].id] == 2)
            try waits[0].reopen()
            let fifth = NativeWaitThreads(waits: waits, now: day(2), after: fourth)
            #expect(lanes(fifth)[waits[2].id] == 2, "A reopened thread does not move an open one.")
            #expect(lanes(fifth)[waits[0].id] == 1)
        }

        @Test func thePictureKeepsTheSoonestWaitsAndTheRecentDecisions() throws {
            var waits = try (1...9).map { try wait("Item \($0)", days: $0) }
            let full = NativeWaitThreads(waits: waits, now: start)
            #expect(full.threads.map(\.id) == waits.prefix(7).map(\.id))
            #expect(full.threads.map(\.lane) == Array(0..<7))
            try waits[0].decide(.skipped, desire: nil, at: day(1))
            try waits[1].decide(.removed, desire: nil, at: day(1))
            #expect(NativeWaitThreads.decided(waits, now: day(2)).map(\.id) == [waits[0].id])
            #expect(NativeWaitThreads.decided(waits, now: day(32)).isEmpty)
        }
    }
#endif
