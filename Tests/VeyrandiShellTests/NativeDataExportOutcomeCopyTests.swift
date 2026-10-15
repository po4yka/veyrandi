import Testing
import VeyrandiApplication
import VeyrandiUI

@MainActor
struct NativeDataExportOutcomeCopyTests {
    @Test(arguments: [false, true])
    func unconfirmedOutcomeExplainsOriginalRecovery(afterSave: Bool) async throws {
        let fixture = try ExportPresentationFixture()
        let session = fixture.session()
        await session.prepare(format: .json, spaceIDs: [fixture.book.spaceID])
        let original = try #require(session.delivery?.prepared)
        await session.approveJSON()
        let attempt = try #require(await session.begin())
        await fixture.deliveryStore.failNextSave(afterSave: afterSave)
        #expect(await session.finish(attempt, outcome: .complete) == false)
        #expect(session.failed && session.delivery?.state == .delivering)
        #expect(
            session.failureExplanationKey == "File delivery is not confirmed. Check the original file before retrying.")
        #expect(session.delivery?.prepared == original)
        await session.checkRetainedOriginal()
        #expect(!session.failed)
        #expect(session.delivery?.state == (afterSave ? .completed : .unknown))
        #expect(session.delivery?.prepared == original)
        #expect(session.delivery?.prepared.payload.bytes == attempt.bytes)
        #expect(await fixture.captureCalls.read() == 1)
        #expect(await fixture.repository.commits == 0)
    }
}
