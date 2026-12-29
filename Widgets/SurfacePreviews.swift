#if DEBUG
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import WidgetKit

    enum SurfacePreviewFixture {
        static let moment = Date(timeIntervalSince1970: 1_790_231_000)

        static func entry(hidden: Bool = false, locked: Bool = false) -> SurfaceEntry {
            SurfaceEntry(
                date: moment,
                previewSnapshot: SurfaceSample.snapshot(
                    on: moment, localeIdentifier: "en_US", hidden: hidden, locked: locked),
                isPlaceholder: false)
        }

        static var shown: SurfaceEntry { entry() }
        static var hiddenEntry: SurfaceEntry { entry(hidden: true) }
        static var lockedEntry: SurfaceEntry { entry(locked: true) }
    }

    private typealias Fixture = SurfacePreviewFixture

    #Preview("Cash flow S", as: .systemSmall) { CashFlowWidget() } timeline: { Fixture.shown }
    #Preview("Cash flow M", as: .systemMedium) { CashFlowWidget() } timeline: { Fixture.shown }
    #Preview("Cash flow L", as: .systemLarge) { CashFlowWidget() } timeline: { Fixture.shown }
    #Preview("Cash flow L hidden", as: .systemLarge) { CashFlowWidget() } timeline: { Fixture.hiddenEntry }
    #Preview("Accounts M hidden", as: .systemMedium) { AccountsWidget() } timeline: { Fixture.hiddenEntry }
    #Preview("Budget S", as: .systemSmall) { BudgetWidget() } timeline: { Fixture.shown }
    #Preview("Budget M hidden", as: .systemMedium) { BudgetWidget() } timeline: { Fixture.hiddenEntry }
    #Preview("Budget L", as: .systemLarge) { BudgetWidget() } timeline: { Fixture.shown }
    #Preview("Budget inline", as: .accessoryInline) { BudgetWidget() } timeline: { Fixture.shown }
    #Preview("Budget rectangle", as: .accessoryRectangular) { BudgetWidget() } timeline: { Fixture.shown }
    #Preview("Accounts M", as: .systemMedium) { AccountsWidget() } timeline: { Fixture.shown }
    #Preview("Upcoming L", as: .systemLarge) { UpcomingWidget() } timeline: { Fixture.shown }
    #Preview("Upcoming rectangle", as: .accessoryRectangular) { UpcomingWidget() } timeline: { Fixture.shown }
    #Preview("Net worth M", as: .systemMedium) { NetWorthWidget() } timeline: { Fixture.shown }
    #Preview("Trip M", as: .systemMedium) { TripWidget() } timeline: { Fixture.shown }
    #Preview("Locked S", as: .systemSmall) { BudgetWidget() } timeline: { Fixture.lockedEntry }
#endif
