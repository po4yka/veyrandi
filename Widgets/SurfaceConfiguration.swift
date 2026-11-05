import AppIntents
import Foundation
import VeyrandiApplication
import WidgetKit

/// What the widget edit sheet offers. Every list comes from the snapshot that the host app wrote, so a locked or
/// unavailable snapshot offers nothing and a widget keeps its defaults. An empty choice means the default.
protocol SurfaceConfigurationIntent: WidgetConfigurationIntent {
    var selection: SystemSurfaceSelection { get }
}

private enum SurfaceChoices {
    static var spaces: [SystemSurfaceContent] { SystemSurfaceSnapshotReader.read()?.spaces ?? [] }

    /// The content of the chosen space, or of the current space while no space is chosen.
    static func space(_ id: UUID?) -> SystemSurfaceContent? {
        spaces.first { $0.spaceID == id } ?? spaces.first
    }
}

struct SurfaceSpaceEntity: AppEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(
        name: LocalizedStringResource("Space", table: "SystemSurfaces"))
    static let defaultQuery = SurfaceSpaceQuery()

    let id: UUID
    let name: String

    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
}

struct SurfaceSpaceQuery: EntityQuery {
    func entities(for identifiers: [UUID]) async throws -> [SurfaceSpaceEntity] {
        try await suggestedEntities().filter { identifiers.contains($0.id) }
    }

    func suggestedEntities() async throws -> [SurfaceSpaceEntity] {
        SurfaceChoices.spaces.map { SurfaceSpaceEntity(id: $0.spaceID, name: $0.spaceName) }
    }
}

struct SurfaceBudgetEntity: AppEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(
        name: LocalizedStringResource("Budget", table: "SystemSurfaces"))
    static let defaultQuery = SurfaceBudgetQuery()

    let id: UUID
    let name: String

    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
}

struct SurfaceBudgetQuery: EntityQuery {
    @IntentParameterDependency<BudgetWidgetIntent>(\.$space) var intent

    func entities(for identifiers: [UUID]) async throws -> [SurfaceBudgetEntity] {
        SurfaceChoices.spaces.flatMap(\.budgets).filter { identifiers.contains($0.budgetID) }
            .map { SurfaceBudgetEntity(id: $0.budgetID, name: $0.name) }
    }

    func suggestedEntities() async throws -> [SurfaceBudgetEntity] {
        (SurfaceChoices.space(intent?.space.id)?.budgets ?? []).map {
            SurfaceBudgetEntity(id: $0.budgetID, name: $0.name)
        }
    }
}

struct SurfaceAccountEntity: AppEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(
        name: LocalizedStringResource("Account", table: "SystemSurfaces"))
    static let defaultQuery = SurfaceAccountQuery()

    let id: UUID
    let name: String

    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
}

struct SurfaceAccountQuery: EntityQuery {
    @IntentParameterDependency<AccountsWidgetIntent>(\.$space) var intent

    func entities(for identifiers: [UUID]) async throws -> [SurfaceAccountEntity] {
        SurfaceChoices.spaces.flatMap { $0.accounts?.rows ?? [] }.filter { identifiers.contains($0.unitID) }
            .map { SurfaceAccountEntity(id: $0.unitID, name: $0.name) }
    }

    func suggestedEntities() async throws -> [SurfaceAccountEntity] {
        (SurfaceChoices.space(intent?.space.id)?.accounts?.rows ?? [])
            .map { SurfaceAccountEntity(id: $0.unitID, name: $0.name) }
    }
}

struct SurfaceTripEntity: AppEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(
        name: LocalizedStringResource("Trip", table: "SystemSurfaces"))
    static let defaultQuery = SurfaceTripQuery()

    let id: UUID
    let name: String

    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
}

struct SurfaceTripQuery: EntityQuery {
    @IntentParameterDependency<TripWidgetIntent>(\.$space) var intent

    func entities(for identifiers: [UUID]) async throws -> [SurfaceTripEntity] {
        SurfaceChoices.spaces.flatMap(\.trips).filter { identifiers.contains($0.tripID) }
            .map { SurfaceTripEntity(id: $0.tripID, name: $0.name) }
    }

    func suggestedEntities() async throws -> [SurfaceTripEntity] {
        (SurfaceChoices.space(intent?.space.id)?.trips ?? []).map { SurfaceTripEntity(id: $0.tripID, name: $0.name) }
    }
}

enum SurfacePeriodChoice: String, AppEnum {
    case current, previous

    static let typeDisplayRepresentation = TypeDisplayRepresentation(
        name: LocalizedStringResource("Period", table: "SystemSurfaces"))
    static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .current: DisplayRepresentation(title: LocalizedStringResource("This month", table: "SystemSurfaces")),
        .previous: DisplayRepresentation(title: LocalizedStringResource("Last month", table: "SystemSurfaces")),
    ]
}

/// The widgets whose only choice is the space: Upcoming and Net worth.
struct SpaceWidgetIntent: SurfaceConfigurationIntent {
    static let title = LocalizedStringResource("Space", table: "SystemSurfaces")

    @Parameter(title: LocalizedStringResource("Space", table: "SystemSurfaces"))
    var space: SurfaceSpaceEntity?

    var selection: SystemSurfaceSelection { .init(spaceID: space?.id) }
}

struct CashFlowWidgetIntent: SurfaceConfigurationIntent {
    static let title = LocalizedStringResource("Cash flow", table: "SystemSurfaces")

    @Parameter(title: LocalizedStringResource("Space", table: "SystemSurfaces"))
    var space: SurfaceSpaceEntity?

    @Parameter(title: LocalizedStringResource("Period", table: "SystemSurfaces"), default: .current)
    var period: SurfacePeriodChoice

    var selection: SystemSurfaceSelection {
        .init(spaceID: space?.id, period: period == .previous ? .previous : .current)
    }
}

struct BudgetWidgetIntent: SurfaceConfigurationIntent {
    static let title = LocalizedStringResource("Budget", table: "SystemSurfaces")

    @Parameter(title: LocalizedStringResource("Space", table: "SystemSurfaces"))
    var space: SurfaceSpaceEntity?

    @Parameter(title: LocalizedStringResource("Budget", table: "SystemSurfaces"))
    var budget: SurfaceBudgetEntity?

    var selection: SystemSurfaceSelection { .init(spaceID: space?.id, budgetID: budget?.id) }
}

struct AccountsWidgetIntent: SurfaceConfigurationIntent {
    static let title = LocalizedStringResource("Accounts", table: "SystemSurfaces")

    @Parameter(title: LocalizedStringResource("Space", table: "SystemSurfaces"))
    var space: SurfaceSpaceEntity?

    @Parameter(title: LocalizedStringResource("Accounts", table: "SystemSurfaces"))
    var accounts: [SurfaceAccountEntity]?

    var selection: SystemSurfaceSelection {
        .init(spaceID: space?.id, accountIDs: Set((accounts ?? []).map(\.id)))
    }
}

struct TripWidgetIntent: SurfaceConfigurationIntent {
    static let title = LocalizedStringResource("Trip", table: "SystemSurfaces")

    @Parameter(title: LocalizedStringResource("Space", table: "SystemSurfaces"))
    var space: SurfaceSpaceEntity?

    @Parameter(title: LocalizedStringResource("Trip", table: "SystemSurfaces"))
    var trip: SurfaceTripEntity?

    var selection: SystemSurfaceSelection { .init(spaceID: space?.id, tripID: trip?.id) }
}
