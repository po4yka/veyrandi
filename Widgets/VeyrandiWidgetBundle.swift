import SwiftUI
import WidgetKit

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
