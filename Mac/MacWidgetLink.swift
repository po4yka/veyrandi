import Foundation
import VeyrandiApplication
import VeyrandiCore

enum MacPage: String, Hashable {
    case overview, transactions, planning, capital, analytics, review
}

struct MacWidgetLink: Equatable {
    let space: UUID
    let page: MacPage
    var month = 0
    var budget: UUID?
    var account: UUID?

    init?(_ link: SystemSurfaceLink, space: UUID) {
        self.space = space
        switch link {
        case .overview(space, let period):
            page = .overview
            if let period { month = period.year * 100 + period.month }
        case .trip(space, _):
            page = .overview
        case .planning(space), .upcoming(space):
            page = .planning
        case .budget(space, let id):
            page = .planning
            budget = id
        case .capital(space), .accounts(space):
            page = .capital
        case .account(space, let id):
            page = .capital
            account = id
        default: return nil
        }
    }
}
