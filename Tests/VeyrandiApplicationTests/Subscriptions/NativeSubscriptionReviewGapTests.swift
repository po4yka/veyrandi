import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativeSubscriptionReviewGapTests {
    let engine: SubscriptionReviewEngineTests
    var fixture: NativeSubscriptionPlanFixture { engine.fixture }

    init() throws { engine = try SubscriptionReviewEngineTests() }

    @Test func theReviewModelOfAnEmptyBookIsEmptyAndTheCompanionAgrees() throws {
        let book = try engine.expenses([])
        let model = try NativeSubscriptionReviewModel(book: book, today: fixture.today)
        let companion = try #require(NativeSubscriptionReviewModel.ifAvailable(book: book, today: fixture.today))
        #expect(model.decisions.isEmpty && model.checks.isEmpty && model.reminders.isEmpty)
        #expect(companion.decisions.count == model.decisions.count)
        #expect(companion.exposure.count == model.exposure.count)
        #expect(companion.reminders.count == model.reminders.count)
    }

    @Test func theCostCalculationOfAPlanMatchesTheThrowingFunction() throws {
        let read = try fixture.read(engine.expenses([]))
        let plan = try engine.monthly("Music", "9.99")
        let expected = try NativeSubscriptionPreparation.evaluate(plan, read: read, cutoff: fixture.today)
        let result = try #require(
            NativeSubscriptionPreparation.calculationIfAvailable(plan, read: read, cutoff: fixture.today))
        #expect(result.value?.scheduledDates == expected.value?.scheduledDates)
        #expect(result.value?.scheduledDates.isEmpty == false)
    }
}
