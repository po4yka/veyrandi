import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct SystemSurfaceLinkTests {
    private static let space = UUID(uuidString: "11111111-2222-4333-8444-555555555555") ?? UUID()
    private static let item = UUID(uuidString: "AAAAAAAA-BBBB-4CCC-8DDD-EEEEEEEEEEEE") ?? UUID()

    static let links: [SystemSurfaceLink] = [
        .overview(spaceID: space), .planning(spaceID: space), .budget(spaceID: space, budgetID: item),
        .upcoming(spaceID: space), .capital(spaceID: space), .accounts(spaceID: space),
        .account(spaceID: space, unitID: item), .goal(spaceID: space, goalID: item),
        .trip(spaceID: space, tripID: item),
        .record(spaceID: space, eventID: item), .subscription(spaceID: space, subscriptionID: item),
        .add(spaceID: space), .add(spaceID: nil), .purchaseWait(spaceID: space, waitID: item),
        .purchaseReview(spaceID: space, eventID: item), .shoppingList(spaceID: space, listID: item),
        .shoppingList(spaceID: nil, listID: nil), .weekendWindow(spaceID: space, windowID: item),
    ]

    @Test(arguments: links) func everyLinkSurvivesItsURL(_ link: SystemSurfaceLink) {
        #expect(SystemSurfaceLink(url: link.url) == link)
    }

    @Test func overviewLinkKeepsItsMonth() throws {
        let month = try FinancialDate(year: 2026, month: 8, day: 1)
        let link = SystemSurfaceLink.overview(spaceID: Self.space, month: month)
        #expect(link.url.absoluteString == "veyrandi://open/overview?space=\(Self.space.uuidString)&period=2026-08")
        #expect(SystemSurfaceLink(url: link.url) == link)
    }

    @Test(arguments: ["2026-13", "2026-8", "2026-08-01", "26-08", "abcd-ef", ""])
    func overviewLinkRejectsAMalformedMonth(_ value: String) throws {
        let text = "veyrandi://open/overview?space=\(Self.space.uuidString)&period=\(value)"
        #expect(SystemSurfaceLink(url: try #require(URL(string: text))) == nil)
    }

    @Test func onlyOverviewTakesAMonth() throws {
        let text = "veyrandi://open/planning?space=\(Self.space.uuidString)&period=2026-08"
        #expect(SystemSurfaceLink(url: try #require(URL(string: text))) == nil)
    }

    @Test func linkURLHoldsOnlyStableIdentifiers() {
        #expect(
            SystemSurfaceLink.budget(spaceID: Self.space, budgetID: Self.item).url.absoluteString
                == "veyrandi://open/budget?space=\(Self.space.uuidString)&id=\(Self.item.uuidString)")
    }

    @Test(arguments: [
        "veyrandi://join#payload",
        "veyrandi://open/unknown?space=11111111-2222-4333-8444-555555555555",
        "veyrandi://open/overview?space=11111111-2222-4333-8444-555555555555&extra=1",
        "veyrandi://open/overview?space=11111111-2222-4333-8444-555555555555"
            + "&space=11111111-2222-4333-8444-555555555555",
        "veyrandi://open/budget?space=11111111-2222-4333-8444-555555555555",
        "veyrandi://open/overview?space=not-a-uuid",
        "veyrandi://open/overview",
        "veyrandi://open/overview?space=11111111-2222-4333-8444-555555555555&id=AAAAAAAA-BBBB-4CCC-8DDD-EEEEEEEEEEEE",
        "veyrandi://open/add?id=AAAAAAAA-BBBB-4CCC-8DDD-EEEEEEEEEEEE",
        "https://open/overview?space=11111111-2222-4333-8444-555555555555",
        "veyrandi://other/overview?space=11111111-2222-4333-8444-555555555555",
        "veyrandi://open/overview?space=11111111-2222-4333-8444-555555555555#part",
    ])
    func malformedLinkIsRejected(_ text: String) throws {
        let url = try #require(URL(string: text))
        #expect(SystemSurfaceLink(url: url) == nil)
    }
}

struct SystemSurfaceSnapshotFileTests {
    @Test func snapshotSurvivesTheFileEncoding() throws {
        let fixture = try SystemSurfaceFixture()
        let trip = try fixture.trip("Now", from: fixture.day(9, 22), to: fixture.day(9, 26))
        let snapshot = SystemSurfaceSnapshotBuilder.snapshot(
            try fixture.input(rates: [fixture.dollarRate()], trips: [trip]))
        guard case .ready = snapshot.state else {
            Issue.record("The fixture gives content.")
            return
        }
        let decoded = try SystemSurfaceSnapshotFile.decode(SystemSurfaceSnapshotFile.encode(snapshot))
        #expect(decoded == snapshot)
        let container = URL(fileURLWithPath: "/container", isDirectory: true)
        #expect(SystemSurfaceSnapshotFile.url(in: container).path == "/container/SystemSurfaces/snapshot.json")
    }

    @Test func amountDecodingRejectsAnUnknownCurrency() throws {
        let valid = Data(#"{"amount":"12.50","currency":"EUR","isEstimated":true}"#.utf8)
        #expect(
            try JSONDecoder().decode(SystemSurfaceAmount.self, from: valid)
                == .init(try Money("12.50", currency: .eur), isEstimated: true))
        let unknown = Data(#"{"amount":"12.50","currency":"XYZ","isEstimated":false}"#.utf8)
        #expect(throws: (any Error).self) { try JSONDecoder().decode(SystemSurfaceAmount.self, from: unknown) }
    }
}
