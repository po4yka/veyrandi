import VeyrandiApplication
import VeyrandiCore

/// Resolves the subject of an Overview route in a published result. `nil` means that the subject is no longer in
/// the result, and the page shows its recovery state instead of another subject.
enum OverviewRouteResolution {
    static func day(_ day: FinancialDate, in snapshot: NativeOverviewSnapshot) -> Set<EntityID<LedgerEvent>>? {
        let match = snapshot.days.first { $0.date == day } ?? snapshot.week.days.first { $0.date == day }
        return match.map { Set($0.eventIDs) }
    }

    static func category(
        _ selector: OverviewRoute.CategorySelector, in snapshot: NativeOverviewSnapshot
    ) -> Set<EntityID<LedgerEvent>>? {
        let categories = selector.scope == .week ? snapshot.week.categories : snapshot.categories
        let match = categories.first {
            $0.categoryID?.rawValue == selector.categoryID && $0.isOther == selector.isOther
        }
        return match.map { Set($0.eventIDs) }
    }

    static func flow(
        _ kind: OverviewRoute.FlowKind, in snapshot: NativeOverviewSnapshot
    ) -> Set<EntityID<LedgerEvent>> {
        Set(snapshot.report.value?.rows.filter { $0.income == (kind == .income) }.map(\.event.id) ?? [])
    }

    static func period(in snapshot: NativeOverviewSnapshot) -> Set<EntityID<LedgerEvent>> {
        Set(snapshot.report.value?.rows.map(\.event.id) ?? [])
    }

    /// The selector that names a category row of a scope.
    static func selector(
        for category: NativeOverviewCategory, scope: OverviewRoute.Scope
    ) -> OverviewRoute.CategorySelector {
        .init(categoryID: category.categoryID?.rawValue, isOther: category.isOther, scope: scope)
    }
}
