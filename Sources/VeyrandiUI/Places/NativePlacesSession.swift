#if os(iOS)
    import CoreLocation
    import Foundation
    import Observation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The state of one Places page: its own account and category filters, its selection, and the map or list view.
    /// The period stays the Analytics period, so Analytics and Places keep one scope.
    @MainActor @Observable
    final class NativePlacesSession {
        var filter = NativeAnalyticsFilter()
        var selection: EntityID<Place>?
        var showsList = false
        private(set) var report: NativePlacesReport?
        private(set) var failed = false

        func reset() {
            filter = .init(); selection = nil; showsList = false
        }

        func reload(_ input: NativeAnalyticsInput?) async {
            failed = false
            guard let input else {
                report = nil
                return
            }
            let narrowed = NativeAnalyticsInput(
                read: input.read, scope: input.scope, today: input.today, reportingCurrency: input.reportingCurrency,
                rates: input.rates, filter: filter)
            let calculation = Task.detached(priority: .userInitiated) {
                try NativePlacesProjection.calculate(narrowed, places: narrowed.read.ledger.catalog.places)
            }
            do {
                let next = try await withTaskCancellationHandler {
                    try await calculation.value
                } onCancel: {
                    calculation.cancel()
                }
                try Task.checkCancellation()
                report = next
                if let selection, !next.places.contains(where: { $0.id == selection }) { self.selection = nil }
            } catch {
                if !Task.isCancelled {
                    failed = true
                    report = nil
                }
            }
        }
    }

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

    /// Reads the authorization of the app and follows its changes. It never asks for access: only the Location level
    /// of a record asks, when the person chooses the current place.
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
