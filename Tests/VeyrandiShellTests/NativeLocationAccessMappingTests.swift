#if os(iOS)
    import CoreLocation
    import Testing
    import VeyrandiApplication

    @testable import VeyrandiUI

    struct NativeLocationAccessMappingTests {
        @Test func cancelledLocationDoesNotStartTheService() async {
            let result = await Task { @MainActor in
                withUnsafeCurrentTask { $0?.cancel() }
                return await NativePlaceTimeLimit.value { "started" }
            }.value
            #expect(result == nil)
        }

        @Test func eachAuthorizationStatusHasOneAccessState() {
            #expect(NativeLocationAccess(CLAuthorizationStatus.notDetermined) == .notAsked)
            #expect(NativeLocationAccess(CLAuthorizationStatus.denied) == .denied)
            #expect(NativeLocationAccess(CLAuthorizationStatus.restricted) == .denied)
            #expect(NativeLocationAccess(CLAuthorizationStatus.authorizedWhenInUse) == .allowed)
        }
    }
#endif
