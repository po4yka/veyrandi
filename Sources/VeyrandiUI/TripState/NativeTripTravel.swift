#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    enum NativeTripTravel {
        static func unit(
            _ tripID: UUID, trips: [NativeOverviewTrip]?, book: LedgerBook?
        ) -> ScopedReference<AccountUnit>? {
            guard let currency = trips?.first(where: { $0.id == tripID })?.extras.travelCurrency,
                let unit = book?.units.first(where: { unit in
                    unit.currency == currency && unit.metadata.state.isActive
                        && book?.accounts.contains { $0.id == unit.account.id && $0.metadata.state.isActive } == true
                })
            else { return nil }
            return .init(spaceID: unit.metadata.spaceID, id: unit.id)
        }
    }
#endif
