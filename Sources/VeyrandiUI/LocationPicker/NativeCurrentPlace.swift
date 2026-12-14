#if os(iOS)
    import CoreLocation
    import Foundation
    import MapKit
    import VeyrandiApplication
    import VeyrandiCore

    enum NativeCurrentPlace {
        enum Failure: Error { case denied, unavailable }

        @MainActor
        static func resolve() async throws -> NativeRecordPlaceResult {
            let session = CLServiceSession(authorization: .whenInUse)
            defer { session.invalidate() }
            try await NativePlaceTimeLimit.result(within: .seconds(30)) { try await awaitConsent() }
            try Task.checkCancellation()
            let location = try await NativePlaceTimeLimit.result { try await position() }
            let accuracy = location.horizontalAccuracy >= 0 ? location.horizontalAccuracy : nil
            let geo = try GeoLocation(
                latitude: location.coordinate.latitude, longitude: location.coordinate.longitude,
                accuracyMeters: accuracy)
            try Task.checkCancellation()
            let named = try await NativePlaceTimeLimit.result { () -> (name: String?, address: String?) in
                guard let lookup = ReverseLookup(location: location) else { return (nil, nil) }
                return try await lookup.result()
            }
            guard let name = named.name else { throw Failure.unavailable }
            return .init(name: name, location: geo, address: named.address)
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

        @MainActor
        private static func awaitConsent() async throws {
            let manager = CLLocationManager()
            if NativeLocationAccess(manager.authorizationStatus) == .denied { throw Failure.denied }
            guard manager.authorizationStatus == .notDetermined else { return }
            for try await update in CLLocationUpdate.liveUpdates() {
                try check(update)
                switch NativeLocationAccess(manager.authorizationStatus) {
                case .allowed: return
                case .denied: throw Failure.denied
                case .notAsked: break
                }
            }
            throw Failure.unavailable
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

    enum NativePlaceTimeLimit {
        @MainActor
        private final class Waiter<Value: Sendable> {
            var continuation: CheckedContinuation<Value, any Error>?
            var work: Task<Void, Never>?
            var timer: Task<Void, Never>?

            func finish(_ result: Result<Value, any Error>) {
                guard let continuation else { return }
                self.continuation = nil
                work?.cancel()
                timer?.cancel()
                work = nil
                timer = nil
                continuation.resume(with: result)
            }
        }

        @MainActor
        static func result<Value: Sendable>(
            within limit: Duration = .seconds(10),
            wait: @escaping @MainActor (Duration) async throws -> Void = { try await Task.sleep(for: $0) },
            _ work: @escaping @MainActor () async throws -> Value
        ) async throws -> Value {
            try Task.checkCancellation()
            let waiter = Waiter<Value>()
            return try await withTaskCancellationHandler {
                try await withCheckedThrowingContinuation { continuation in
                    waiter.continuation = continuation
                    waiter.work = Task {
                        do { waiter.finish(.success(try await work())) } catch { waiter.finish(.failure(error)) }
                    }
                    waiter.timer = Task {
                        do { try await wait(limit) } catch { return }
                        waiter.finish(.failure(NativeCurrentPlace.Failure.unavailable))
                    }
                }
            } onCancel: {
                Task { @MainActor in waiter.finish(.failure(CancellationError())) }
            }
        }

        @MainActor
        static func value<Value: Sendable>(
            within limit: Duration = .seconds(10), _ work: @escaping @MainActor () async throws -> Value
        ) async -> Value? {
            do { return try await result(within: limit, work) } catch { return nil }
        }
    }
#endif
