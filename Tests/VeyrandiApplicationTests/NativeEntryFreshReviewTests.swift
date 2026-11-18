import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeEntryFreshReviewTests {
    @Test func aFreshReviewKeepsTheForeignCurrencyAndTheCaptureSource() throws {
        let fixture = try NativeEntryFixture()
        var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day, inputLocaleIdentifier: "en_US")
        draft.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        draft.amountText = "10"
        draft.amountCurrency = .usd
        draft.foreignCurrency = .usd
        draft.captureSource = NativeCaptureSource.allCases.first

        let fresh = try draft.startingFreshReview()

        #expect(fresh.operationID != draft.operationID)
        #expect(fresh.foreignCurrency == .usd)
        #expect(fresh.amountCurrency == .usd)
        #expect(fresh.captureSource == draft.captureSource)
        #expect(fresh.eventID == draft.eventID)
    }
}
