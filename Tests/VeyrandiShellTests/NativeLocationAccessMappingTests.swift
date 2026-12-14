#if os(iOS)
    import CoreLocation
    import Testing
    import VeyrandiApplication

    @testable import VeyrandiUI

    @MainActor
    struct NativeLocationAccessMappingTests {
        @Test func aDeniedCurrentLocationKeepsItsError() async {
            await #expect(throws: NativeCurrentPlace.Failure.denied) {
                try await NativePlaceTimeLimit.result { () -> Int in throw NativeCurrentPlace.Failure.denied }
            }
        }

        @Test func aSlowLocationTimesOut() async {
            let (updates, writer) = AsyncStream<Int>.makeStream()
            defer { writer.finish() }
            await #expect(throws: NativeCurrentPlace.Failure.unavailable) {
                try await NativePlaceTimeLimit.result(
                    wait: { #expect($0 == .seconds(10)) },
                    {
                        var update = updates.makeAsyncIterator()
                        return await update.next()
                    })
            }
        }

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
