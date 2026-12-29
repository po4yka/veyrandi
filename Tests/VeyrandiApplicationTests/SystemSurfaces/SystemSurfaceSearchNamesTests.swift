import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct SystemSurfaceSearchNamesTests {
    private func book(goal name: String) throws -> (NativeEntryFixture, LedgerBook, NativeGoalInput) {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        var input = NativeGoalInput(spaceID: fixture.space)
        input.name = name
        input.currency = .eur
        let prepared = try NativeGoalPreparation.prepare(
            input, amount: Money("300", currency: .eur), read: fixture.read(book), deviceID: fixture.device,
            at: fixture.instant)
        return (fixture, try book.applying(prepared.command, at: fixture.instant).book, input)
    }

    @Test func namesHoldAccountsAndGoalsWithLinksAndNoAmount() throws {
        let (fixture, book, goal) = try book(goal: "Trip 2027")
        let names = SystemSurfaceSearchNames.names(of: book, amountsHidden: false)
        let space = fixture.space.rawValue
        #expect(
            Set(names) == [
                .init(
                    kind: .account, name: "Source",
                    link: .account(spaceID: space, unitID: fixture.sourceUnit.id.rawValue)),
                .init(
                    kind: .account, name: "Destination",
                    link: .account(spaceID: space, unitID: fixture.destinationUnit.id.rawValue)),
                .init(kind: .goal, name: "Trip 2027", link: .goal(spaceID: space, goalID: goal.goalID.rawValue)),
            ])
        #expect(!names.contains { $0.name.contains("300") || $0.name.contains("500") })
    }

    @Test func hiddenAmountsTurnEachDigitOfANameIntoADot() throws {
        let (_, book, _) = try book(goal: "Trip 2027")
        let goal = SystemSurfaceSearchNames.names(of: book, amountsHidden: true).first { $0.kind == .goal }
        #expect(goal?.name == "Trip ••••")
    }

    @Test func anAccountWithTwoCurrenciesGivesOneName() throws {
        let (fixture, book, _) = try book(goal: "Trip")
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let second = try AccountUnit(
            metadata: metadata, account: .init(spaceID: fixture.space, id: fixture.source.id), currency: .usd)
        let added = try book.applying(fixture.command("usd", [.unit(second)]), at: fixture.instant).book
        let names = SystemSurfaceSearchNames.names(of: added, amountsHidden: false)
        #expect(names.filter { $0.name == "Source" }.count == 1)
    }
}
