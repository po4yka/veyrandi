#if os(iOS)
    import CoreLocation
    import Testing
    import VeyrandiApplication

    @testable import VeyrandiUI

    struct NativeLocationAccessMappingTests {
        @Test func eachAuthorizationStatusHasOneAccessState() {
            #expect(NativeLocationAccess(CLAuthorizationStatus.notDetermined) == .notAsked)
            #expect(NativeLocationAccess(CLAuthorizationStatus.denied) == .denied)
            #expect(NativeLocationAccess(CLAuthorizationStatus.restricted) == .denied)
            #expect(NativeLocationAccess(CLAuthorizationStatus.authorizedWhenInUse) == .allowed)
        }
    }
#endif
