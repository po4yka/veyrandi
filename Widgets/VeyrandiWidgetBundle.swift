import SwiftUI
// swiftlint:disable:next unused_import
import WidgetKit  // WidgetBundle.main(); the analyzer does not see the @main use.

/// The widgets, the Add entry control, and the trip Live Activity. Every surface reads the snapshot that the host
/// app wrote; none of them writes financial data.
@main
struct VeyrandiWidgetBundle: WidgetBundle {
    var body: some Widget {
        CashFlowWidget()
        BudgetWidget()
        AccountsWidget()
        UpcomingWidget()
        NetWorthWidget()
        TripWidget()
        AddEntryControl()
        TripLiveActivity()
    }
}
