#if os(iOS)
    import CoreLocation
    import Foundation
    import Observation
    import VeyrandiApplication

    extension NativeLocationAccess {
        init(_ status: CLAuthorizationStatus) {
            switch status {
            case .authorizedAlways, .authorizedWhenInUse: self = .allowed
            case .denied, .restricted: self = .denied
            case .notDetermined: self = .notAsked
            @unknown default: self = .denied
            }
        }
    }

    @MainActor @Observable
    final class NativeLocationAccessMonitor: NSObject, CLLocationManagerDelegate {
        private(set) var access = NativeLocationAccess.notAsked
        @ObservationIgnored private let manager = CLLocationManager()

        override init() {
            super.init()
            access = .init(manager.authorizationStatus)
            manager.delegate = self
        }

        nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
            let status = manager.authorizationStatus
            MainActor.assumeIsolated { access = .init(status) }
        }
    }
#endif
