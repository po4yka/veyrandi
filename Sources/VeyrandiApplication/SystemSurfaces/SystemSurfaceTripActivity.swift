public import Foundation
public import VeyrandiCore

/// The privacy projection of the trip Live Activity. The app submits only this content.
public enum SystemSurfaceTripActivity {
    /// The content for `day`, or nil when no trip is in progress. The app lock and the generic Lock Screen
    /// choice remove the name and the amounts; hidden mode removes them with its own caption.
    public static func content(  // swiftlint:disable:this function_parameter_count
        _ content: SystemSurfaceContent?, day: FinancialDate, now: Date, amountsHidden: Bool, appLocked: Bool,
        lockScreenOutput: SystemSurfaceLockScreenOutput, palette: NativePalette = .slate
    ) -> SystemSurfaceTripActivityContent? {
        guard let trip = content?.trip,
            case .inProgress(let index, let count) = SystemSurfaceDisplay.tripPhase(trip.dates, on: day)
        else { return nil }
        let disclosure: SystemSurfaceTripActivityContent.Disclosure =
            appLocked ? .generic : amountsHidden ? .hidden : lockScreenOutput == .generic ? .generic : .shown
        let shown = disclosure == .shown
        return .init(
            name: shown ? trip.name : nil, day: index, dayCount: count, currency: trip.currency,
            spent: shown ? trip.spent : nil,
            planned: shown ? trip.planned : nil, disclosure: disclosure, palette: palette, updatedAt: now)
    }
}
