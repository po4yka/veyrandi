public import Foundation
public import VeyrandiCore

/// The privacy projection of the trip Live Activity. The app submits only this content.
public enum SystemSurfaceTripActivity {
    /// The payload retained by ActivityKit. The widget reads a current snapshot when it renders details.
    public static func payload(_ content: SystemSurfaceTripActivityContent) -> SystemSurfaceTripActivityContent {
        .init(
            name: nil, day: content.day, dayCount: content.dayCount, currency: content.currency,
            spent: nil, planned: nil, disclosure: content.disclosure == .hidden ? .hidden : .generic,
            palette: content.palette, updatedAt: content.updatedAt)
    }

    /// An active trip can use details only from its own current space and trip.
    public static func display(
        _ payload: SystemSurfaceTripActivityContent, snapshot: SystemSurfaceSnapshot?, spaceID: UUID, tripID: UUID
    ) -> SystemSurfaceTripActivityContent {
        guard let snapshot, let book = snapshot.spaces.first(where: { $0.spaceID == spaceID }),
            book.trip?.tripID == tripID,
            let current = content(
                book, day: snapshot.day, now: snapshot.generatedAt, amountsHidden: snapshot.amountsHidden,
                appLocked: false, lockScreenOutput: snapshot.lockScreenOutput, palette: snapshot.palette)
        else { return self.payload(payload) }
        return current
    }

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
