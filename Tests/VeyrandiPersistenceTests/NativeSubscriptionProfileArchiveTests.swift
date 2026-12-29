import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeSubscriptionProfileArchiveTests {
    @Test func profileAndAccountExpirySurviveTheArchiveAndRestoreMapsThePayingAccount() throws {
        let fixture = try NativeLedgerFixture()
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let expiry = try FinancialDate(year: 2027, month: 1, day: 31)
        let card = try Account(metadata: metadata, name: "Card", type: .credit, expiry: expiry)
        let base = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
            .applying(fixture.command("card", [.account(card)]), at: fixture.instant).book
        let owner = try NativeSubscriptionOwnerTests().annual(fixture)
        let profile = try SubscriptionProfile(
            kind: .video, service: "netflix", paymentAccount: .init(spaceID: fixture.space, id: card.id),
            website: SubscriptionProfile.website(from: "example.com/plan"),
            usage: .init(inUse: false, day: fixture.day), reminder: .daysBefore(3))
        let profiled = try NativeSubscriptionEditing.profile(owner, profile: profile, at: fixture.instant)
        let command = try NativeSubscriptionOwnerTests().ownerCommand(
            profiled, original: nil, read: fixture.read(base), fixture: fixture)
        let book = try base.applying(command, at: fixture.instant).book
        let archive = try LedgerArchive.decode(LedgerArchive.encode(book), spaceID: fixture.space)
        #expect(archive == book)
        #expect(archive.accounts.first { $0.id == card.id }?.expiry == expiry)
        #expect(archive.planning.subscriptions.first?.subscription.profile == profile)
        let restored = try LedgerRestore.rebuild(archive, destination: SpaceID())
        let restoredCard = try #require(restored.book.accounts.first { $0.name == "Card" })
        #expect(restoredCard.expiry == expiry)
        let restoredProfile = try #require(restored.book.planning.subscriptions.first?.subscription.profile)
        #expect(restoredProfile.paymentAccount?.id == restoredCard.id)
        #expect(restoredProfile.website == profile.website)
        #expect(restoredProfile.service == "netflix")
        #expect(restoredProfile.reminder == .daysBefore(3))
    }
}
