import SwiftUI
// swiftlint:disable:next unused_import
import WidgetKit

@main
struct VeyrandiWidgetBundle: WidgetBundle {
    init() {
        NativeFailureLogSink.install()
    }

    var body: some Widget {
        CashFlowWidget()
        BudgetWidget()
        AccountsWidget()
        UpcomingWidget()
        NetWorthWidget()
        TripWidget()
        #if os(iOS)
            LifeTimeWidget()
            AddEntryControl()
            TripLiveActivity()
            LifeLiveActivity()
        #endif
    }
}
