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
        let matches: (NativeOverviewCategory) -> Bool = {
            $0.categoryID?.rawValue == selector.categoryID && $0.isOther == selector.isOther
        }
        // The Other row of the Overview strip groups the smaller categories; it is not in the ledger result.
        let grouped = selector.isOther ? (try? NativeOverviewProjection.chartCategories(categories)) : nil
        let match = categories.first(where: matches) ?? grouped?.first(where: matches)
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

    /// One snapshot of the Net worth history as its detail page shows it: the Capital point of the day, the change
    /// since the previous snapshot, and whether the day is today.
    struct CapitalSnapshot: Hashable {
        let point: NativeOverviewCapitalPoint
        /// The history drops the change of the first snapshot and a change that crosses an incomplete snapshot.
        let change: Money?
        let isCurrent: Bool
    }

    /// The snapshot of `day` in the history that the Net worth page builds from the published result, or `nil` when
    /// the day is no longer one of its snapshots. An incomplete snapshot resolves too: its page shows the figures
    /// as unavailable.
    static func capitalSnapshot(_ day: FinancialDate, in snapshot: NativeOverviewSnapshot) -> CapitalSnapshot? {
        let history = NativeNetWorthHistory(points: snapshot.capital.monthly, today: snapshot.query.today)
        guard let row = history.rows.first(where: { $0.date == day }),
            let point = snapshot.capital.monthly.first(where: { $0.date == day })
        else { return nil }
        return CapitalSnapshot(point: point, change: row.change, isCurrent: row.isCurrent)
    }

    /// The selector that names a category row of a scope.
    static func selector(
        for category: NativeOverviewCategory, scope: OverviewRoute.Scope
    ) -> OverviewRoute.CategorySelector {
        .init(categoryID: category.categoryID?.rawValue, isOther: category.isOther, scope: scope)
    }
}
