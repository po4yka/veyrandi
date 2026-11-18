import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

/// The tag scope of a challenge (rule 7): a tag on a record or on a part covers the whole part, and a tag on a split
/// covers that split.
@Suite("Native challenge tag scope")
struct NativeChallengeTagTests {
    let fixture: NativePurchaseFixture
    let tag: VeyrandiCore.Tag

    init() throws {
        fixture = try NativePurchaseFixture()
        tag = try VeyrandiCore.Tag(
            metadata: RecordMetadata(spaceID: fixture.space, createdAt: fixture.entry.instant), name: "Treats")
    }

    private var reference: ScopedReference<VeyrandiCore.Tag> { .init(spaceID: fixture.space, id: tag.id) }

    private func challenge(_ allowance: String) throws -> NativeSpendingChallenge {
        try NativeSpendingChallenge(
            name: "No treats", period: .init(start: fixture.day(10, 1), end: fixture.day(10, 31)),
            tags: [tag.id], allowance: fixture.money(allowance))
    }

    /// The event with tag links that `targets` builds from it.
    private func tagged(
        _ event: LedgerEvent, _ targets: (LedgerEvent) -> [ClassificationTarget]
    ) throws -> LedgerEvent {
        try LedgerEvent(
            id: event.id, metadata: event.metadata, dates: event.dates,
            content: .init(
                components: event.components, movements: event.movements,
                classifications: event.content.classifications,
                tagLinks: targets(event).map { try TagLink(target: $0, tag: reference) }))
    }

    private func book(_ events: [LedgerEvent]) throws -> LedgerBook {
        let (base, _) = try fixture.book([])
        let withTag = try base.applying(fixture.entry.command("tag", [.tag(tag)]), at: fixture.entry.instant).book
        guard !events.isEmpty else { return withTag }
        return try withTag.applying(
            fixture.entry.command("tagged", events.map { .event($0) }), at: fixture.entry.instant
        ).book
    }

    @Test("A no-spend challenge for a tag: a tagged 12.50 expense on 14 Oct is Over; an untagged one does not count")
    func recordTag() throws {
        let space = fixture.space
        let treat = try tagged(
            fixture.event(.init(amount: "12.50", day: fixture.day(10, 14), category: fixture.eatingOut))
        ) { [.event(.init(spaceID: space, id: $0.id))] }
        let plain = try fixture.event(.init(amount: "40.00", day: fixture.day(10, 15), category: fixture.eatingOut))
        let book = try book([treat, plain])
        let today = try fixture.day(10, 20)
        let status = try NativeChallenges.status(
            challenge("0"), read: fixture.entry.read(book), rates: [], captures: [], today: today)
        #expect(status == .over(spent: try fixture.money("12.50"), records: [treat.id]))
        let days = try NativeChallenges.days(challenge("0"), ledger: book, captures: [], today: today)
        #expect(days[13].state == .consumed)
        #expect(days[14].state == .avoided)
    }

    @Test("A tag on one split counts that split only: 20.00 of a 60.00 part, 50.00 − 20.00 = 30.00 left")
    func splitTag() throws {
        let space = fixture.space
        let split = try tagged(
            fixture.splitExpense("20.00", of: fixture.eatingOut, "40.00", of: fixture.shopping, day: fixture.day(10, 5))
        ) { event in
            [.split(.init(spaceID: space, id: event.content.classifications[0].id))]
        }
        // A tag on the part covers the whole part of 60.00.
        let part = try tagged(
            fixture.splitExpense("20.00", of: fixture.eatingOut, "40.00", of: fixture.shopping, day: fixture.day(10, 6))
        ) { event in
            [.component(.init(spaceID: space, id: event.components[0].id))]
        }
        func status(_ events: [LedgerEvent]) throws -> NativeChallengeStatus {
            try NativeChallenges.status(
                challenge("50.00"), read: fixture.entry.read(try book(events)), rates: [], captures: [],
                today: fixture.day(10, 20))
        }
        #expect(try status([split]) == .onTrack(left: try fixture.money("30.00")))
        #expect(try status([part]) == .over(spent: try fixture.money("60.00"), records: [part.id]))
    }

    @Test("A draft has no tag yet, so it keeps a tag challenge Unknown; a challenge needs a scope")
    func draftAndScope() throws {
        let draft = try NativeWalletCapture(
            amount: fixture.money("8.00"), merchant: "Cafe Lumen", card: "",
            capturedAt: fixture.berlin(10, 14, 12, 0), timeZoneIdentifier: "Europe/Berlin")
        let status = try NativeChallenges.status(
            challenge("0"), read: fixture.entry.read(try book([])), rates: [], captures: [draft],
            today: fixture.day(10, 20))
        #expect(status == .unknown(drafts: 1, left: try fixture.money("0")))
        #expect(throws: DomainValidationError.self) {
            try NativeSpendingChallenge(
                name: "Empty", period: .init(start: fixture.day(10, 1), end: fixture.day(10, 31)),
                allowance: fixture.money("0"))
        }
    }
}
