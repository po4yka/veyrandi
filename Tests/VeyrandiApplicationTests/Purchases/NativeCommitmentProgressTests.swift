import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Native commitment progress")
struct NativeCommitmentProgressTests {
    let fixture: NativePurchaseFixture

    init() throws { fixture = try NativePurchaseFixture() }

    private func wait(_ name: String, _ price: Money, days: Int, from start: Date) throws -> NativePurchaseWait {
        try NativePurchaseWait(name: name, price: price, startedAt: start, tierDays: days, timeZoneIdentifier: "UTC")
    }

    @Test("A wait rule lists the open waits at or above its amount, the first to end first")
    func waiting() throws {
        let start = try fixture.berlin(10, 1, 12, 0)
        let now = start.addingTimeInterval(5 * 86_400)
        let threshold = try fixture.money("200.00")
        var skipped = try wait("Lamp", try fixture.money("300.00"), days: 30, from: start)
        try skipped.decide(.skipped, desire: nil, at: now)
        let waits = [
            try wait("Bike", try fixture.money("900.00"), days: 30, from: start),
            try wait("Phone", try fixture.money("200.00"), days: 14, from: start),
            try wait("Book", try fixture.money("199.99"), days: 14, from: start),
            try wait("Ended", try fixture.money("500.00"), days: 2, from: start),
            try wait("No rate", try Money("900.00", currency: .usd), days: 14, from: start),
            skipped,
        ]
        let listed = NativeCommitments.waiting(waits, from: threshold, rates: nil, at: now)
        #expect(listed.map(\.name) == ["Phone", "Bike"])
        #expect(abs(listed[0].place(onDays: 14, at: now) - 5.0 / 14.0) < 0.001)
        #expect(listed[1].place(onDays: 14, at: now) == 0)
        #expect(abs(listed[1].place(onDays: 14, at: start.addingTimeInterval(23 * 86_400)) - 0.5) < 0.001)
    }

    @Test("A pending change fills its 48 hours from the moment of the change")
    func delay() throws {
        let now = try fixture.berlin(10, 13, 14, 0)
        let rule = NativeCommitmentRule.waitAtOrAbove(try fixture.money("200.00"), days: 14)
        var commitment = NativeSpendingCommitment(rule: rule)
        commitment.change(to: nil, paused: false, at: now)
        let change = try #require(commitment.pending)
        #expect(change.scheduledAt == now)
        #expect(change.progress(at: now) == 0)
        #expect(change.progress(at: now.addingTimeInterval(12 * 3_600)) == 0.25)
        #expect(change.progress(at: now.addingTimeInterval(72 * 3_600)) == 1)
    }
}
