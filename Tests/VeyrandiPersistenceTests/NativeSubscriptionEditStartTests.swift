import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

/// An edit before the first charge starts on that charge: Core needs the anchor on or before the start of the terms.
struct NativeSubscriptionEditStartTests {
    @Test func anUnchangedEditOfEachExampleSubscriptionPassesReviewBeforeItsFirstCharge() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let space = SpaceID()
        let device = UUID()
        let owner = try LocalIdentity(id: .init(), displayName: "Synthetic owner")
        let repository = try SwiftDataLedgerRepository(
            storeURL: root.appending(path: "ledger.sqlite"), spaceID: space, localOwner: owner)
        let overview = try SwiftDataOverviewStore(storeURL: root.appending(path: "overview.sqlite"))
        let sample = try NativeOverviewSampleDataset(scope: .init(ownerID: owner.id, spaceID: space), deviceID: device)
        _ = try await sample.seed(repository: repository, overviewStore: overview)
        let read = try await repository.read(spaceID: space)
        let today = try FinancialDate(year: 2026, month: 9, day: 24)
        #expect(read.ledger.planning.subscriptions.count == 3)
        for original in read.ledger.planning.subscriptions {
            let term = try #require(original.terms.last { $0.metadata.state.hasFinancialEffect })
            let recurrence = try #require(original.recurrences.last { $0.terms.metadata.state.isActive })
            let start = NativeSubscriptionEditing.editStart(original, today: today)
            #expect(start == recurrence.anchor, "\(original.subscription.name) starts the edit on its first charge.")
            let change = NativeSubscriptionDatedChange(
                name: original.subscription.name, currency: term.currency, charge: term.charge,
                settings: recurrence.terms.settings, anchor: recurrence.anchor,
                dates: try .init(start: start, end: term.effective.end), priceID: .init(), recurrenceID: .init())
            let plan = try NativeSubscriptionEditing.datedChange(original, change: change, at: sample.referenceInstant)
            let prepared = try NativeSubscriptionPreparation.prepare(
                .init(
                    proposed: plan, original: original, operationID: UUID(), cutoff: today,
                    timeZoneIdentifier: "UTC"),
                read: read, deviceID: device, at: sample.referenceInstant)
            #expect(prepared.plan.subscription.id == original.subscription.id)
        }
    }

    @Test func anEditAfterTheAnchorStartsToday() throws {
        let fixture = try NativeLedgerFixture()
        let owner = try NativeSubscriptionOwnerTests().annual(fixture)
        let later = try fixture.day.adding(days: 10)
        #expect(NativeSubscriptionEditing.editStart(owner, today: later) == later)
    }
}
