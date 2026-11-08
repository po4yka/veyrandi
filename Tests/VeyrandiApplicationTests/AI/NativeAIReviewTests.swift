import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeAIReviewTests {
    private let space = SpaceID()

    private func day(_ month: Int, _ day: Int) throws -> FinancialDate {
        try FinancialDate(year: 2026, month: month, day: day)
    }

    @Test func aMonthlyReviewCoversTheCalendarMonth() throws {
        let policy = try NativeAIReviewPolicy(spaceID: space, name: "Monthly review", cadence: .monthly)
        #expect(try policy.period(today: day(11, 8), firstWeekday: 2).start == (try day(11, 1)))
        #expect(try policy.period(today: day(11, 30), firstWeekday: 2).start == (try day(11, 1)))
        #expect(try policy.period(today: day(12, 1), firstWeekday: 2).start == (try day(12, 1)))
    }

    /// 8 November 2026 is a Sunday.
    @Test func aWeeklyReviewStartsOnTheFirstWeekday() throws {
        let policy = try NativeAIReviewPolicy(spaceID: space, name: "Weekly review", cadence: .weekly)
        #expect(try policy.period(today: day(11, 8), firstWeekday: 2).start == (try day(11, 2)))
        #expect(try policy.period(today: day(11, 8), firstWeekday: 1).start == (try day(11, 8)))
        #expect(try policy.period(today: day(11, 9), firstWeekday: 2).start == (try day(11, 9)))
        #expect(try policy.period(today: day(11, 7), firstWeekday: 1).start == (try day(11, 1)))
        #expect(throws: DomainValidationError.self) { try policy.period(today: day(11, 8), firstWeekday: 8) }
    }

    @Test(arguments: ["", "   ", String(repeating: "a", count: 81)])
    func aReviewNeedsAShortName(_ name: String) {
        #expect(throws: DomainValidationError.self) {
            try NativeAIReviewPolicy(spaceID: space, name: name, cadence: .monthly)
        }
    }

    @Test func editsKeepTheIdentityOfTheReview() throws {
        let policy = try NativeAIReviewPolicy(spaceID: space, name: " Monthly review ", cadence: .monthly)
        #expect(policy.name == "Monthly review")
        let paused = try policy.with(paused: true)
        #expect(paused.id == policy.id && paused.paused && paused.cadence == .monthly)
        let weekly = try paused.with(name: "Weekly", cadence: .weekly, paused: false)
        #expect(weekly.id == policy.id && weekly.name == "Weekly" && weekly.cadence == .weekly && !weekly.paused)
    }

    @Test func onlyAValidatedRunOfTheSamePeriodCountsAsDone() async throws {
        let fixture = try SpendingFixture()
        let policy = try NativeAIReviewPolicy(spaceID: fixture.entry.space, name: "Monthly", cadence: .monthly)
        let period = try policy.period(today: fixture.entry.day, firstWeekday: 2)
        let model = SpendingModel()
        let service = try fixture.service(model)
        func run(_ mark: NativeAIReviewMark?) async throws -> NativeAnalysisRecord {
            let prepared = try await service.prepare(try fixture.request(review: mark))
            guard case .saved(let record, _) = try await service.perform(prepared) else {
                throw NativeAnalysisFailure.generationFailed
            }
            return record
        }
        let other = try await run(nil)
        #expect(policy.completedRun(for: period, in: [other]) == nil)
        let earlier = try await run(.init(policy: policy.id, period: try FinancialDate(year: 2026, month: 8, day: 1)))
        #expect(policy.completedRun(for: period, in: [other, earlier]) == nil)
        let done = try await run(policy.mark(period))
        #expect(done.prepared.request.review == policy.mark(period))
        #expect(policy.completedRun(for: period, in: [other, earlier, done]) == done)
    }
}
