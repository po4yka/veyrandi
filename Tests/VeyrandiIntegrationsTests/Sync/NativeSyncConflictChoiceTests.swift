import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeSyncConflictChoiceTests {
    private let records: NativeSyncRecords
    private let cloud = NativeSyncTestCloud()

    init() throws { records = try NativeSyncRecords() }

    private func conflicted() async throws -> (NativeSyncTestDevice, NativeSyncTestDevice, NativeSyncConflict) {
        let first = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        try await first.commit(records.setup, at: records.start)
        try await first.commit([.event(try records.expense("12.50"))], at: records.start.addingTimeInterval(1))
        let kit = try await first.engine.enable()
        _ = try await first.engine.sync()
        let second = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        try await second.engine.join(kit)
        _ = try await second.engine.sync()
        let original = try #require(try await first.book().events.first)
        let (fromFirst, firstExpected) = try records.edit(original, note: "First device")
        let (fromSecond, secondExpected) = try records.edit(original, note: "Second device")
        try await first.commit([.event(fromFirst)], expected: firstExpected, at: records.start.addingTimeInterval(10))
        try await second.commit(
            [.event(fromSecond)], expected: secondExpected, at: records.start.addingTimeInterval(20))
        _ = try await first.engine.sync()
        let status = try await second.engine.sync()
        return (first, second, try #require(status.conflicts.first))
    }

    @Test func aConflictShowsTheKeptAndTheRejectedVersionOfTheRecord() async throws {
        let (first, second, conflict) = try await conflicted()
        defer { first.remove(); second.remove() }
        let versions = try await second.engine.versions(of: conflict)
        #expect(versions.records.count == 1)
        #expect(versions.records.first?.current?.content.note == "First device")
        #expect(versions.records.first?.rejected?.content.note == "Second device")
    }

    @Test func previewingAnOlderRejectedEditPreservesTheLaterAcceptedVersion() async throws {
        let (first, second, conflict) = try await conflicted()
        defer { first.remove(); second.remove() }
        let event = try #require(try await second.book().events.first)
        let (later, expected) = try records.edit(event, note: "Accepted later")
        try await second.commit([.event(later)], expected: expected, at: records.start.addingTimeInterval(30))
        let before = try await second.book()
        let versions = try await second.engine.versions(of: conflict)
        #expect(versions.records.first?.current?.content.note == "Accepted later")
        #expect(versions.records.first?.rejected?.content.note == "Second device")
        #expect(try await second.book() == before)
    }

    @Test func keepingTheRejectedVersionAppliesItOnEveryDevice() async throws {
        let (first, second, conflict) = try await conflicted()
        defer { first.remove(); second.remove() }
        try await second.engine.keepRejected(conflict, at: records.start.addingTimeInterval(30))
        #expect(try await second.engine.status().conflicts.isEmpty)
        #expect(try await second.book().events.first?.content.note == "Second device")
        _ = try await second.engine.sync()
        _ = try await first.engine.sync()
        #expect(try await first.book().events.first?.content.note == "Second device")
        #expect(try await first.book().events == second.book().events)
    }

    @Test func keepingTheRejectedVersionTwiceAppliesItOnce() async throws {
        let (first, second, conflict) = try await conflicted()
        defer { first.remove(); second.remove() }
        try await second.engine.keepRejected(conflict, at: records.start.addingTimeInterval(30))
        let kept = try await second.book()
        try await second.engine.keepRejected(conflict, at: records.start.addingTimeInterval(40))
        #expect(try await second.book().generation == kept.generation)
        #expect(try await second.book().events == kept.events)
    }

    @Test func keepingTheCurrentVersionOnlyClosesTheConflict() async throws {
        let (first, second, conflict) = try await conflicted()
        defer { first.remove(); second.remove() }
        try await second.engine.dismiss(conflict)
        #expect(try await second.engine.status().conflicts.isEmpty)
        #expect(try await second.book().events.first?.content.note == "First device")
    }
}
