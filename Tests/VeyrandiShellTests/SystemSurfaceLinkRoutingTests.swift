import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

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
            (.upcoming(spaceID: space), .planningAgenda),
            (.accounts(spaceID: space), .root(.capital)),
            (
                .account(spaceID: space, unitID: item),
                .route(.accountUnit(root: .capital, spaceID: space, unitID: item))
            ),
            (.goal(spaceID: space, goalID: item), .route(.goal(root: .planning, spaceID: space, goalID: item))),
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
            (
                .purchaseWait(spaceID: space, waitID: item),
                .route(.purchaseFocus(root: .planning, spaceID: space, focus: .wait(item)))
            ),
            (
                .purchaseReview(spaceID: space, eventID: item),
                .route(.purchaseFocus(root: .planning, spaceID: space, focus: .review(item)))
            ),
            (
                .shoppingList(spaceID: space, listID: item),
                .route(.shoppingList(root: .planning, spaceID: space, listID: item))
            ),
            (.shoppingList(spaceID: nil, listID: nil), .route(.lifeTools(root: .planning, spaceID: space))),
            (
                .weekendWindow(spaceID: space, windowID: item),
                .route(.weekendWindow(root: .planning, spaceID: space, windowID: item))
            ),
        ]
        for (link, target) in cases {
            #expect(SystemSurfaceLinkTarget.resolve(link, mountedSpaceID: space) == target)
        }
    }

    @Test("A link for another known space switches the space, unless the app holds it")
    func knownSpaceSwitches() {
        let link = SystemSurfaceLink.budget(spaceID: other, budgetID: item)
        #expect(SystemSurfaceLinkTarget.resolve(link, mountedSpaceID: space, otherSpaces: [other]) == .space(other))
        #expect(
            SystemSurfaceLinkTarget.resolve(link, mountedSpaceID: space, otherSpaces: [other], keepsSpace: true)
                == .none)
        #expect(SystemSurfaceLinkTarget.resolve(link, mountedSpaceID: space, otherSpaces: [UUID()]) == .none)
    }

    @Test func aKnownLinkWaitsForTheRegistryAndAnIdleShell() {
        let link = SystemSurfaceLink.budget(spaceID: other, budgetID: item)
        #expect(
            SystemSurfaceLinkTarget.resolveWhenReady(
                link, mountedSpaceID: space, otherSpaces: nil, canLeaveSpace: true) == nil)
        #expect(
            SystemSurfaceLinkTarget.resolveWhenReady(
                link, mountedSpaceID: space, otherSpaces: [other], canLeaveSpace: false) == nil)
        #expect(
            SystemSurfaceLinkTarget.resolveWhenReady(
                link, mountedSpaceID: space, otherSpaces: [other], canLeaveSpace: true) == .space(other))
        let missing = SystemSurfaceLinkTarget.resolveWhenReady(
            link, mountedSpaceID: space, otherSpaces: [], canLeaveSpace: true)
        #expect(missing == SystemSurfaceLinkTarget.none)
    }

    @Test func aLinkInTheMountedSpaceResolvesAtOnce() {
        let mounted = SystemSurfaceLink.budget(spaceID: space, budgetID: item)
        let direct = SystemSurfaceLinkTarget.resolve(mounted, mountedSpaceID: space)
        #expect(
            SystemSurfaceLinkTarget.resolveWhenReady(
                mounted, mountedSpaceID: space, otherSpaces: nil, canLeaveSpace: false) == direct)
        #expect(direct != .none)
    }

    @Test("An Overview link with a month returns to the root of Overview in that month")
    func overviewMonth() throws {
        let state = makeShellState()
        let gregorian = Calendar(identifier: .gregorian)
        let now = gregorian.dateComponents([.year, .month], from: state.now)
        let month = try FinancialDate(year: try #require(now.year), month: try #require(now.month), day: 1)
        state.selectMonth(try #require(gregorian.date(byAdding: .year, value: -1, to: state.now)))
        state.selection = .capital
        state.open(.upcoming(spaceID: space), mountedSpaceID: space, at: state.now)
        state.open(.overview(spaceID: space, month: month), mountedSpaceID: space, at: state.now)
        #expect(state.selection == .overview)
        #expect(state.path(for: .overview).isEmpty)
        #expect(gregorian.isDate(state.month(reference: nil), equalTo: state.now, toGranularity: .month))
    }

    @Test("A month outside the book keeps the shown month")
    func overviewMonthOutsideTheBook() throws {
        let state = makeShellState()
        let shown = state.month(reference: nil)
        let far = try FinancialDate(year: 2099, month: 1, day: 1)
        state.open(.overview(spaceID: space, month: far), mountedSpaceID: space, at: Date())
        #expect(state.selection == .overview)
        #expect(state.month(reference: nil) == shown)
    }

    @Test("A link for an unknown space is ignored")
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

    @Test("A link to a record, account or budget that the book lacks opens the tab root and pushes nothing")
    func missingTargetOpensTheRoot() throws {
        let day = try FinancialDate(year: 2026, month: 10, day: 15)
        let setup = NativeAccountSetup()
        let command = try setup.command(
            .init(name: "Cash", type: .cash, opening: Money("5", currency: Currency(code: "USD")), date: day),
            spaceID: SpaceID(space), deviceID: UUID(), instant: Date(timeIntervalSince1970: 0))
        let book = try LedgerBook(spaceID: SpaceID(space)).applying(command, at: Date(timeIntervalSince1970: 0)).book
        let state = makeShellState()
        state.open(
            .account(spaceID: space, unitID: setup.unitID.rawValue), mountedSpaceID: space, book: book, at: Date())
        #expect(state.selection == .capital && state.path(for: .capital).count == 1)
        let missing: [(SystemSurfaceLink, RootDestination)] = [
            (.account(spaceID: space, unitID: item), .capital),
            (.record(spaceID: space, eventID: item), .transactions),
            (.budget(spaceID: space, budgetID: item), .planning),
            (.goal(spaceID: space, goalID: item), .planning),
        ]
        for (link, root) in missing {
            state.selection = .overview
            state.open(link, mountedSpaceID: space, book: book, at: Date())
            #expect(state.selection == root && state.path(for: root).isEmpty)
        }
    }

    @Test("An Upcoming link returns to the root of Planning, where the agenda is")
    func upcomingOpensTheAgenda() {
        let state = makeShellState()
        state.open(.budget(spaceID: space, budgetID: item), mountedSpaceID: space, at: Date())
        state.selection = .capital
        state.open(.upcoming(spaceID: space), mountedSpaceID: space, at: Date())
        #expect(state.selection == .planning)
        #expect(state.path(for: .planning).isEmpty)
    }

    @Test("Opening a link pushes the route on its own stack")
    func openPushesRoute() {
        let state = makeShellState()
        state.open(.record(spaceID: space, eventID: item), mountedSpaceID: space, at: Date())
        #expect(state.selection == .transactions)
        #expect(
            state.path(for: .transactions) == [.transactionEvent(root: .transactions, spaceID: space, eventID: item)])
    }

    @Test("A link for another space changes no tab and no stack")
    func otherSpaceKeepsStacks() {
        let state = makeShellState()
        state.selection = .capital
        state.open(.trip(spaceID: other, tripID: item), mountedSpaceID: space, at: Date())
        #expect(state.selection == .capital)
        #expect(RootDestination.allCases.allSatisfy { state.path(for: $0).isEmpty })
    }

    @Test("An Add link presents the Add sheet only when no sheet is open")
    func addKeepsAnOpenSheet() {
        let state = makeShellState()
        state.open(.add(spaceID: nil), mountedSpaceID: space, at: Date())
        #expect(state.sheet == .add)
        state.sheet = .settings
        state.open(.add(spaceID: space), mountedSpaceID: space, at: Date())
        #expect(state.sheet == .settings)
    }
}

@Suite("System surface palette")
struct SystemSurfacePaletteAssetTests {
    @Test("Each palette color of a system surface has an asset, and palettes differ")
    func everyAssetExists() throws {
        let catalog = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sources/VeyrandiPresentation/Resources/Colors.xcassets")
        for asset in SystemSurfacePaletteAsset.allCases {
            let names = NativePalette.allCases.map { asset.name($0) }
            #expect(Set(names).count == NativePalette.allCases.count)
            for name in names {
                let path = catalog.appendingPathComponent(name + ".colorset").path
                #expect(FileManager.default.fileExists(atPath: path), "\(name)")
            }
        }
    }
}
