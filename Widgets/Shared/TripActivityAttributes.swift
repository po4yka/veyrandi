import ActivityKit
import Foundation
import VeyrandiApplication

struct TripActivityAttributes: ActivityAttributes {
    typealias ContentState = SystemSurfaceTripActivityContent

    let tripID: UUID
    let spaceID: UUID
}
