import ActivityKit
import Foundation
import VeyrandiApplication

/// The trip Live Activity. The host app projects the content for privacy before it submits it.
struct TripActivityAttributes: ActivityAttributes {
    typealias ContentState = SystemSurfaceTripActivityContent

    let tripID: UUID
    let spaceID: UUID
}
