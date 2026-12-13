#if os(iOS)
    import Foundation
    import Observation
    import VeyrandiApplication
    import VeyrandiCore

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
                rates: input.rates, filter: filter, includesImported: input.includesImported)
            do {
                let next = try await offMainActor {
                    try NativePlacesProjection.calculate(narrowed, places: narrowed.read.ledger.catalog.places)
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
#endif
