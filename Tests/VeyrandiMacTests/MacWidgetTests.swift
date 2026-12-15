import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct MacWidgetTests {
    @Test func spotlightOpensOnlyPublicSections() {
        let links = MacSpotlightLink.sections
        #expect(links.map(\.page) == [.overview, .transactions, .planning, .capital, .analytics])
        for link in links {
            #expect(MacSpotlightLink(identifier: link.identifier)?.page == link.page)
            #expect(MacSpotlightLink(identifier: link.identifier + "." + UUID().uuidString) == nil)
        }
        #expect(MacSpotlightLink(identifier: MacSpotlightLink.domain + ".review") == nil)
        #expect(MacSpotlightLink(identifier: "transactions") == nil)
    }

    @Test func linksOpenOnlyTheMatchingBookAndNeverStartAnEntry() throws {
        let space = UUID()
        let account = UUID()
        let budget = UUID()
        let day = try FinancialDate(year: 2026, month: 11, day: 1)
        let overview = try #require(MacWidgetLink(.overview(spaceID: space, month: day), space: space))
        #expect(overview.page == .overview)
        #expect(overview.month == 202611)
        let link = SystemSurfaceLink.account(spaceID: space, unitID: account)
        let parsed = try #require(SystemSurfaceLink(url: link.url))
        #expect(MacWidgetLink(parsed, space: space)?.account == account)
        #expect(MacWidgetLink(parsed, space: UUID()) == nil)
        #expect(MacWidgetLink(.budget(spaceID: space, budgetID: budget), space: space)?.budget == budget)
        #expect(MacWidgetLink(.add(spaceID: space), space: space) == nil)
    }

    @MainActor @Test func monthlyReviewUsesTheChosenHourAndStopsForALockedBook() async throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let read = try fixture.read(book)
        let source = MacWidgetPublisher.Source(
            basis: read.basis, name: "Test book", currency: try NativeCurrencyPreferences(), overview: nil,
            today: fixture.day, locale: Locale(identifier: "en_US"), timeZone: .gmt, masked: false)
        let snapshot = try await MacWidgetPublisher.snapshot(source, read: read)
        #expect(snapshot.macReminders(.fresh).isEmpty)
        let choice = SystemSurfacePreferences(monthlyReview: true, upcomingHour: 18)
        let plans = snapshot.macReminders(choice)
        #expect(!plans.isEmpty)
        #expect(plans.allSatisfy { $0.fireHour == 18 && $0.disclosure == .monthlyReview && $0.fireDay.day == 1 })
        let locked = SystemSurfaceSnapshot(
            generatedAt: fixture.instant, day: fixture.day, timeZoneID: "UTC", localeIdentifier: "en_US",
            amountsHidden: true, state: .locked)
        #expect(locked.macReminders(choice).isEmpty)
    }

    @MainActor @Test func maskingReplacesTheSnapshotAndLockCancelsOutstandingWork() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let location = SystemSurfaceSnapshotFile.url(in: root)
        let publisher = MacWidgetPublisher(container: root, reload: {})
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let read = try fixture.read(book)
        let preferences = try NativeCurrencyPreferences()
        func source(_ masked: Bool) -> MacWidgetPublisher.Source {
            .init(
                basis: read.basis, name: "Test book", currency: preferences, overview: nil,
                today: fixture.day, locale: Locale(identifier: "en_US"), timeZone: .gmt, masked: masked)
        }
        publisher.update(source(false), read: read)
        await publisher.finish()
        let visible = try SystemSurfaceSnapshotFile.decode(Data(contentsOf: location))
        let row = try #require(visible.widgetSpaces.first?.accounts?.rows.first)
        #expect(row.original != nil)
        publisher.update(source(true), read: read)
        await publisher.finish()
        let hidden = try SystemSurfaceSnapshotFile.decode(Data(contentsOf: location))
        let masked = try #require(hidden.widgetSpaces.first?.accounts?.rows.first)
        #expect(masked.name != row.name)
        #expect(masked.original == nil)
        #expect(masked.converted == nil)
        publisher.update(source(false), read: read)
        publisher.update(nil, read: nil)
        await publisher.finish()
        #expect(!FileManager.default.fileExists(atPath: location.path))
    }
}
