public import Foundation
public import VeyrandiCore

/// The generic payload for a trip in progress.
public enum SystemSurfaceTripActivity {
    public static func content(
        _ content: SystemSurfaceContent?, day: FinancialDate, now: Date, palette: NativePalette = .slate
    ) -> SystemSurfaceTripActivityContent? {
        guard let trip = content?.trip,
            case .inProgress(let index, let count) = SystemSurfaceDisplay.tripPhase(trip.dates, on: day)
        else { return nil }
        return .init(day: index, dayCount: count, palette: palette, updatedAt: now)
    }
}
