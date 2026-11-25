import Testing
import VeyrandiApplication

struct NativeAIFailureChargeTests {
    @Test func aChangedRouteMayHaveACharge() {
        #expect(NativeAIFailure.routeChanged.mayHaveCharge)
    }

    @Test func aServerErrorIsNotSentAgain() {
        #expect(NativeAIFailure.serverError.chargeUnknown)
        #expect(!NativeAIFailure.serverError.isTransient)
        #expect(NativeAIFailure.rateLimited.isTransient && NativeAIFailure.overloaded.isTransient)
    }

    @Test func onlyAConnectionLostOnTheWayHasAnUnknownCharge() {
        #expect(!NativeAIFailure.offline.mayHaveCharge)
        #expect(NativeAIFailure.connectionLost.chargeUnknown)
    }

    @Test(arguments: [NativeAIFailure.missingKey, .keyRejected, .rateLimited, .overLimit, .limitUnchecked, .offline])
    func aFailureBeforeTheModelRunHasNoCharge(failure: NativeAIFailure) {
        #expect(!failure.mayHaveCharge)
    }
}
