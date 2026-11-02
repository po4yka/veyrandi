import Foundation
import Testing
import VeyrandiApplication

@testable import VeyrandiUI

@Suite("System surface link routing")
@MainActor
struct SystemSurfaceLinkRoutingTests {
    private let space = UUID()
    private let other = UUID()
    private let item = UUID()

    @Test("Each link of the mounted space opens its destination")
    func mountedSpaceTargets() {
        let cases: [(SystemSurfaceLink, SystemSurfaceLinkTarget)] = [
            (.overview(spaceID: space), .root(.overview)),
            (.planning(spaceID: space), .root(.planning)),
            (.capital(spaceID: space), .root(.capital)),
            (.budget(spaceID: space, budgetID: item), .route(.budget(root: .planning, spaceID: space, budgetID: item))),
            (.upcoming(spaceID: space), .route(.overview(spaceID: space, .upcoming))),
            (.accounts(spaceID: space), .route(.accounts(root: .capital, spaceID: space))),
            (
                .account(spaceID: space, unitID: item),
                .route(.accountUnit(root: .capital, spaceID: space, unitID: item))
            ),
            (.trip(spaceID: space, tripID: item), .route(.overview(spaceID: space, .trip(tripID: item)))),
            (
                .record(spaceID: space, eventID: item),
                .route(.transactionEvent(root: .transactions, spaceID: space, eventID: item))
            ),
            (
                .subscription(spaceID: space, subscriptionID: item),
                .route(.subscription(root: .planning, spaceID: space, ownerID: item))
            ),
            (.add(spaceID: space), .add),
            (.add(spaceID: nil), .add),
        ]
        for (link, target) in cases {
            #expect(SystemSurfaceLinkTarget.resolve(link, mountedSpaceID: space) == target)
        }
    }

    @Test("A link for another space is ignored")
    func otherSpaceIsIgnored() {
        let links: [SystemSurfaceLink] = [
            .overview(spaceID: other), .planning(spaceID: other), .budget(spaceID: other, budgetID: item),
            .upcoming(spaceID: other), .capital(spaceID: other), .accounts(spaceID: other),
            .account(spaceID: other, unitID: item), .trip(spaceID: other, tripID: item),
            .record(spaceID: other, eventID: item), .subscription(spaceID: other, subscriptionID: item),
            .add(spaceID: other),
        ]
        for link in links {
            #expect(SystemSurfaceLinkTarget.resolve(link, mountedSpaceID: space) == .none)
        }
    }

    @Test("Opening a link pushes the route on its own stack")
    func openPushesRoute() {
        let state = makeShellState()
        state.open(.record(spaceID: space, eventID: item), mountedSpaceID: space)
        #expect(state.selection == .transactions)
        #expect(
            state.path(for: .transactions) == [.transactionEvent(root: .transactions, spaceID: space, eventID: item)])
    }

    @Test("A link for another space changes no tab and no stack")
    func otherSpaceKeepsStacks() {
        let state = makeShellState()
        state.selection = .capital
        state.open(.trip(spaceID: other, tripID: item), mountedSpaceID: space)
        #expect(state.selection == .capital)
        #expect(RootDestination.allCases.allSatisfy { state.path(for: $0).isEmpty })
    }

    @Test("An Add link presents the Add sheet only when no sheet is open")
    func addKeepsAnOpenSheet() {
        let state = makeShellState()
        state.open(.add(spaceID: nil), mountedSpaceID: space)
        #expect(state.sheet == .add)
        state.sheet = .settings
        state.open(.add(spaceID: space), mountedSpaceID: space)
        #expect(state.sheet == .settings)
    }
}
