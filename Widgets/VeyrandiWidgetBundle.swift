import SwiftUI
// swiftlint:disable:next unused_import
import WidgetKit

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
