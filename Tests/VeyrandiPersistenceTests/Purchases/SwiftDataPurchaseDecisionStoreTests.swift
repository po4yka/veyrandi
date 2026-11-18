import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct SwiftDataPurchaseDecisionStoreTests {
    @Test func everyKindOfDecisionSurvivesReopenAndAStaleSaveConflicts() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("purchase-decisions.sqlite")
        let space = SpaceID()
        let store = try SwiftDataPurchaseDecisionStore(storeURL: url, spaceID: space)
        let empty = try await store.read()
        #expect(empty == NativePurchaseBook())
        let start = Date(timeIntervalSince1970: 1_792_000_000)
        let price = try Money("240.00", currency: .eur)
        var wait = try NativePurchaseWait(
            name: "Headphones", price: price, category: .init(), payee: "Store", startedAt: start, tierDays: 7,
            timeZoneIdentifier: "Europe/Berlin", desireAtStart: 4, note: "Synthetic")
        try wait.extend(days: 2)
        try wait.decide(.bought(event: .init()), desire: 2, at: start.addingTimeInterval(86_400))
        let day = try FinancialDate(year: 2026, month: 10, day: 10)
        var commitment = NativeSpendingCommitment(
            rule: .cap(category: .init(), period: .weekly, limit: try Money("100", currency: .eur)))
        commitment.change(to: nil, paused: false, at: start)
        let book = NativePurchaseBook(
            waits: [wait],
            reviews: [.init(event: .init(), answer: .notWorthIt, reason: "Late", answeredOn: day, returnBy: day)],
            commitments: [commitment, .init(rule: .waitAtOrAbove(try Money("50", currency: .eur), days: 1))],
            challenges: [
                try .init(
                    name: "No eating out", period: .init(start: day, end: day.adding(days: 20)), categories: [.init()],
                    allowance: Money("0", currency: .eur))
            ],
            captures: [
                try .init(
                    amount: Money("42.80", currency: .eur), merchant: "Cafe", card: "Card", capturedAt: start,
                    timeZoneIdentifier: "Europe/Berlin")
            ],
            settings: .init(reviewCategories: [.init()], smallPurchaseThreshold: try Money("10", currency: .eur)))
        let saved = try await store.save(book, expectedRevision: .initial)
        #expect(saved.revision == Revision(1))
        let reopened = try SwiftDataPurchaseDecisionStore(storeURL: url, spaceID: space)
        #expect(try await reopened.read() == saved)
        await #expect(throws: DomainValidationError.self) {
            _ = try await reopened.save(book, expectedRevision: .initial)
        }
    }

    @Test("A book that the store cannot read back is refused and leaves the stored book readable")
    func unreadableBookIsRefusedBeforeItReplacesTheStoredBook() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = try SwiftDataPurchaseDecisionStore(
            storeURL: folder.appendingPathComponent("purchase-decisions.sqlite"), spaceID: SpaceID())
        var wait = try NativePurchaseWait(
            name: "Headphones", price: Money("240.00", currency: .eur),
            startedAt: Date(timeIntervalSince1970: 1_792_000_000), tierDays: 7, timeZoneIdentifier: "Europe/Berlin")
        wait.name = ""
        await #expect(throws: DomainValidationError.self) {
            _ = try await store.save(NativePurchaseBook(waits: [wait]), expectedRevision: .initial)
        }
        #expect(try await store.read() == NativePurchaseBook())
    }
}
