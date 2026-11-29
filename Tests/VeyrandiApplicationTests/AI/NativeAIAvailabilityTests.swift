import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

private struct KeyServiceFailure: Error {}

private struct KeyService: NativeAIService {
    let handles: Set<UUID>
    let failing: Bool

    func generate(_ request: NativeAIStructuredRequest, provider: NativeAIProvider) async throws
        -> NativeAIStructuredResponse
    { throw KeyServiceFailure() }

    func connect(key: String, provider: NativeAIProvider, handle: UUID) async throws -> NativeAIAccountFacts {
        throw KeyServiceFailure()
    }

    func account(_ provider: NativeAIProvider) async throws -> NativeAIAccountFacts { throw KeyServiceFailure() }

    func storedHandles(_ provider: NativeAIProvider) async throws -> Set<UUID> {
        if failing { throw KeyServiceFailure() }
        return handles
    }

    func removeKey(_ provider: NativeAIProvider, handle: UUID) async throws {
        if failing { throw KeyServiceFailure() }
    }

    func catalog(_ provider: NativeAIProvider, handle: UUID, at instant: Date) async throws -> NativeAIModelCatalog {
        throw KeyServiceFailure()
    }

    func exchangeOpenRouterCode(_ code: String, verifier: String, handle: UUID) async throws -> NativeAIAccountFacts {
        throw KeyServiceFailure()
    }
}

struct NativeAIAvailabilityTests {
    private let space = SpaceID()

    @Test func storedHandlesAreReturnedWhenReadable() async {
        let handle = UUID()
        let service = KeyService(handles: [handle], failing: false)
        #expect(await service.storedHandlesIfReadable(.anthropic) == [handle])
    }

    @Test func storedHandlesAreNilWhenTheKeychainFails() async {
        let service = KeyService(handles: [UUID()], failing: true)
        #expect(await service.storedHandlesIfReadable(.anthropic) == nil)
    }

    @Test func removingAKeyReportsSuccessOrAKeptOrphan() async {
        let removed = await KeyService(handles: [], failing: false).removeKeyOrKeepOrphan(.openAI, handle: UUID())
        let kept = await KeyService(handles: [], failing: true).removeKeyOrKeepOrphan(.openAI, handle: UUID())
        #expect(removed)
        #expect(!kept)
    }

    @Test func validatedPolicyTrimsTheNameAndRejectsBlankOrLongNames() throws {
        let policy = try #require(
            NativeAIReviewPolicy.validated(spaceID: space, name: "  Weekly  ", cadence: .weekly))
        #expect(policy.name == "Weekly")
        #expect(policy.cadence == .weekly)
        #expect(!policy.paused)
        #expect(NativeAIReviewPolicy.validated(spaceID: space, name: "   ", cadence: .weekly) == nil)
        let long = String(repeating: "a", count: NativeAIReviewPolicy.longestName + 1)
        #expect(NativeAIReviewPolicy.validated(spaceID: space, name: long, cadence: .monthly) == nil)
    }

    @Test func updatedPolicyKeepsIdentityAndRejectsABlankName() throws {
        let policy = try NativeAIReviewPolicy(spaceID: space, name: "Weekly", cadence: .weekly)
        let changed = try #require(policy.updated(name: "Monthly", cadence: .monthly))
        #expect(changed.id == policy.id)
        #expect(changed.name == "Monthly")
        #expect(changed.cadence == .monthly)
        #expect(policy.updated(name: "", cadence: .monthly) == nil)
    }

    @Test func pausedKeepsEveryOtherField() throws {
        let policy = try NativeAIReviewPolicy(spaceID: space, name: "Weekly", cadence: .weekly)
        let paused = policy.paused(true)
        #expect(paused.paused)
        #expect(paused.id == policy.id)
        #expect(paused.name == "Weekly")
        #expect(!paused.paused(false).paused)
    }

    @Test func currentPeriodStartsOnTheFirstWeekdayOrNilForAnInvalidOne() throws {
        let today = try FinancialDate(year: 2026, month: 9, day: 24)
        let monday = try FinancialDate(year: 2026, month: 9, day: 21)
        let firstOfMonth = try FinancialDate(year: 2026, month: 9, day: 1)
        let weekly = try NativeAIReviewPolicy(spaceID: space, name: "W", cadence: .weekly)
        #expect(weekly.currentPeriod(today: today, firstWeekday: 2)?.start == monday)
        #expect(weekly.currentPeriod(today: today, firstWeekday: 0) == nil)
        let monthly = try NativeAIReviewPolicy(spaceID: space, name: "M", cadence: .monthly)
        #expect(monthly.currentPeriod(today: today, firstWeekday: 1)?.start == firstOfMonth)
    }
}
