import Foundation
import Synchronization
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiPresentation

enum NativeSubmissionFailure: Error { case storage }

final class NativeSubmissionFault: Sendable {
    let enabled = Mutex(false)
}

@MainActor
struct NativePlanningSubmissionFixture {
    let root: URL
    let repository: SwiftDataLedgerRepository
    let session: NativeLedgerSession
    let fault: NativeSubmissionFault
    let day: FinancialDate
    let instant: Date
    let device: UUID

    static func make() async throws -> Self {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let space = SpaceID(), device = UUID()
        let day = try FinancialDate(year: 2026, month: 10, day: 14)
        let instant = Date(timeIntervalSince1970: 1_791_979_200)
        let fault = NativeSubmissionFault()
        let owner = try LocalIdentity(id: .init(), displayName: "Synthetic submission owner")
        let repository = try SwiftDataLedgerRepository(
            storeURL: root.appending(path: "ledger.sqlite"), spaceID: space, localOwner: owner,
            commitObserver: { stage in
                if case .beforeSave = stage, fault.enabled.withLock({ $0 }) {
                    throw NativeSubmissionFailure.storage
                }
            }, clock: Date.init)
        let setup = try NativeAccountSetup().command(
            .init(name: "Cash", type: .cash, opening: Money("500", currency: .eur), date: day),
            spaceID: space, deviceID: device, instant: instant)
        _ = try await repository.commit(
            setup, expectedBasis: repository.read(spaceID: space).basis, at: instant)
        let reviews = try SwiftDataLedgerCommandReviewStore(
            storeURL: root.appending(path: "reviews.sqlite"), spaceID: space)
        let session = try NativeLedgerSession(
            repository: repository,
            draftStore: SwiftDataEntryDraftStore(storeURL: root.appending(path: "drafts.sqlite"), spaceID: space),
            entryDefaultsStore: SwiftDataEntryDefaultsStore(storeURL: root.appending(path: "defaults.sqlite")),
            reviewStore: reviews,
            planningDraftStore: SwiftDataPlanningDraftStore(
                storeURL: root.appending(path: "planning.sqlite"), spaceID: space),
            executor: SwiftDataReviewedCommandExecutor(ledger: repository, reviews: reviews),
            spaceID: space, deviceID: device, now: Date.init)
        await session.load()
        return .init(
            root: root, repository: repository, session: session, fault: fault,
            day: day, instant: instant, device: device)
    }

    func budget() throws -> NativeCashBudgetPrepared {
        var input = NativeCashBudgetInput(
            spaceID: session.spaceID, anchor: day, horizonEnd: try day.adding(days: 13))
        input.name = "Food"; input.category = .named("Groceries"); input.currency = .eur; input.cycle = .weeks(1)
        guard let read = session.financialRead else { throw NativeSubmissionFailure.storage }
        return try NativeCashBudgetPreparation.prepare(input, read: read, deviceID: device, at: instant)
    }

    func assignment(_ budget: NativeCashBudgetPrepared) throws -> NativeCashBudgetAssignmentPrepared {
        var input = NativeCashBudgetAssignmentInput(
            budget: budget.source, period: budget.source.plan.periods[0], cutoff: day, timeZoneIdentifier: "UTC")
        input.source = .pool
        guard let read = session.financialRead else { throw NativeSubmissionFailure.storage }
        return try NativeCashBudgetAssignmentPreparation.prepare(
            input, amount: Money("100", currency: .eur), read: read, deviceID: device, at: instant)
    }

    func release(
        _ budget: NativeCashBudgetPrepared, assignment: NativeCashBudgetAssignmentPrepared
    ) throws -> NativeCashBudgetUsePrepared {
        var input = NativeCashBudgetUseInput(
            budget: budget.source, period: budget.source.plan.periods[0], allocation: assignment.review.allocation,
            cutoff: day, timeZoneIdentifier: "UTC")
        input.choice = .released(confirmedProtectedRelease: true)
        guard let read = session.financialRead else { throw NativeSubmissionFailure.storage }
        return try NativeCashBudgetUsePreparation.prepare(
            input, amount: Money("40", currency: .eur), read: read, deviceID: device, at: instant)
    }

    func dispose() { try? FileManager.default.removeItem(at: root) }
}
