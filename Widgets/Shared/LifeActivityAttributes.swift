import ActivityKit
import Foundation
import VeyrandiApplication

struct LifeActivityAttributes: ActivityAttributes {
    typealias ContentState = SystemSurfaceLifeActivityContent

    let kind: SystemSurfaceLifeActivityTarget.Kind
    let itemID: UUID
    let spaceID: UUID

    var target: SystemSurfaceLifeActivityTarget { .init(kind: kind, id: itemID) }
}
