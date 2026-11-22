#if os(iOS)
    import CoreLocation
    import Foundation
    import MapKit
    import VeyrandiApplication
    import VeyrandiCore

    /// The current place of the person. It asks for when-in-use access when the person chooses this action, reads one
    /// position, and stops. Apple Maps receives that position to name the place. The position is saved only when the
    /// record is saved.
    enum NativeCurrentPlace {
        enum Failure: Error { case denied, unavailable }

        @MainActor
        static func resolve() async throws -> NativeRecordPlaceResult {
            let session = CLServiceSession(authorization: .whenInUse)
            defer { session.invalidate() }
            try await awaitConsent()
            // A cancelled request reads no position and sends none to Apple Maps.
            try Task.checkCancellation()
            guard let location = await NativePlaceTimeLimit.value({ try await position() }) else {
                throw Failure.unavailable
            }
            let accuracy = location.horizontalAccuracy >= 0 ? location.horizontalAccuracy : nil
            let geo = try GeoLocation(
                latitude: location.coordinate.latitude, longitude: location.coordinate.longitude,
                accuracyMeters: accuracy)
            try Task.checkCancellation()
            let named = await NativePlaceTimeLimit.value { () -> (name: String?, address: String?) in
                guard let lookup = ReverseLookup(location: location) else { return (nil, nil) }
                return try await lookup.result()
            }
            guard let name = named?.name else { throw Failure.unavailable }
            return .init(name: name, location: geo, address: named?.address)
        }

        @MainActor
        private final class ReverseLookup {
            private let request: MKReverseGeocodingRequest

            init?(location: CLLocation) {
                guard let request = MKReverseGeocodingRequest(location: location) else { return nil }
                self.request = request
            }

            func result() async throws -> (name: String?, address: String?) {
                try await withTaskCancellationHandler {
                    try Task.checkCancellation()
                    return try await withCheckedThrowingContinuation { reply in
                        request.getMapItems { items, error in
                            if let error { reply.resume(throwing: error); return }
                            let item = items?.first
                            let short = item?.address?.shortAddress
                            reply.resume(returning: (item?.name ?? short, short ?? item?.address?.fullAddress))
                        }
                    }
                } onCancel: {
                    Task { @MainActor in self.request.cancel() }
                }
            }
        }

        /// The system prompt has no time limit: the person reads the consent, and the prompt holds the screen.
        @MainActor
        private static func awaitConsent() async throws {
            let manager = CLLocationManager()
            guard manager.authorizationStatus == .notDetermined else { return }
            for try await update in CLLocationUpdate.liveUpdates() {
                try check(update)
                if manager.authorizationStatus != .notDetermined { return }
            }
        }

        @MainActor
        private static func position() async throws -> CLLocation {
            for try await update in CLLocationUpdate.liveUpdates() {
                try Task.checkCancellation()
                try check(update)
                if let location = update.location { return location }
            }
            throw Failure.unavailable
        }

        private static func check(_ update: CLLocationUpdate) throws {
            if update.authorizationDenied || update.authorizationDeniedGlobally || update.authorizationRestricted {
                throw Failure.denied
            }
        }
    }

    /// Done waits for a MapKit or Core Location result. A stalled service must not hold the sheet, and a MapKit call
    /// can outlive its cancellation, so the wait ends at the limit whether or not the work stops.
    enum NativePlaceTimeLimit {
        @MainActor
        private final class Waiter<Value: Sendable> {
            private var continuation: CheckedContinuation<Value?, Never>?

            init(_ continuation: CheckedContinuation<Value?, Never>) { self.continuation = continuation }

            func finish(_ value: Value?) {
                continuation?.resume(returning: value)
                continuation = nil
            }
        }

        @MainActor
        private final class Stop {
            var run: (() -> Void)?
        }

        /// The work runs in its own task, so the limit can end the wait. A cancelled caller stops the work at once:
        /// a request that the person cancelled must not go on to read or send a position.
        @MainActor
        static func value<Value: Sendable>(
            within limit: Duration = .seconds(10), _ work: @escaping @MainActor () async throws -> Value
        ) async -> Value? {
            guard !Task.isCancelled else { return nil }
            let stop = Stop()
            return await withTaskCancellationHandler {
                await withCheckedContinuation { continuation in
                    let waiter = Waiter(continuation)
                    let task = Task { @MainActor in waiter.finish(try? await work()) }
                    stop.run = {
                        task.cancel()
                        waiter.finish(nil)
                    }
                    Task { @MainActor in
                        try? await Task.sleep(for: limit)
                        stop.run?()
                    }
                }
            } onCancel: {
                Task { @MainActor in stop.run?() }
            }
        }
    }
#endif
