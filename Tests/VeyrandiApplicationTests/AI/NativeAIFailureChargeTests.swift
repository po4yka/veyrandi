import Testing
import VeyrandiApplication

struct NativeAIFailureChargeTests {
    /// OpenRouter reports a changed route in a complete answer with usage, so the request is paid. The meter
    /// releases the held estimate only for a failure that cannot have a charge.
    @Test func aChangedRouteMayHaveACharge() {
        #expect(NativeAIFailure.routeChanged.mayHaveCharge)
    }

    /// A server error has an unknown charge, so a second send under one held estimate could be a second charge.
    @Test func aServerErrorIsNotSentAgain() {
        #expect(NativeAIFailure.serverError.chargeUnknown)
        #expect(!NativeAIFailure.serverError.isTransient)
        #expect(NativeAIFailure.rateLimited.isTransient && NativeAIFailure.overloaded.isTransient)
    }

    @Test(arguments: [NativeAIFailure.missingKey, .keyRejected, .rateLimited, .overLimit, .limitUnchecked])
    func aFailureBeforeTheModelRunHasNoCharge(failure: NativeAIFailure) {
        #expect(!failure.mayHaveCharge)
    }
}
