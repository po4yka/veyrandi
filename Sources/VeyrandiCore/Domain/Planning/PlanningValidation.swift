import Foundation

enum PlanningValidation {
    static func identifierOrder(
        _ lhs: ScopedReference<EventComponent>, _ rhs: ScopedReference<EventComponent>
    ) -> Bool {
        (lhs.spaceID.rawValue.uuidString, lhs.id.rawValue.uuidString)
            < (rhs.spaceID.rawValue.uuidString, rhs.id.rawValue.uuidString)
    }
}
