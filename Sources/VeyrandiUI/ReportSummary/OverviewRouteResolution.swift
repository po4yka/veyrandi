import Foundation
import VeyrandiApplication
import VeyrandiCore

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
        let grouped = selector.isOther ? NativeOverviewProjection.chartCategoriesIfAvailable(categories) : nil
        let match = categories.first(where: matches) ?? grouped?.first(where: matches)
        return match.map { Set($0.eventIDs) }
    }

    static func monthChange(
        _ categoryID: UUID?, in month: NativeOverviewMonthChange
    ) -> NativeOverviewMonthChange.Category? {
        month.categories.first { $0.categoryID?.rawValue == categoryID }
    }

    static func flow(
        _ kind: OverviewRoute.FlowKind, in snapshot: NativeOverviewSnapshot
    ) -> Set<EntityID<LedgerEvent>> {
        Set(snapshot.report.value?.rows.filter { $0.income == (kind == .income) }.map(\.event.id) ?? [])
    }

    static func period(in snapshot: NativeOverviewSnapshot) -> Set<EntityID<LedgerEvent>> {
        Set(snapshot.report.value?.rows.map(\.event.id) ?? [])
    }

    struct CapitalSnapshot: Hashable {
        let point: NativeOverviewCapitalPoint
        let change: Money?
        let isCurrent: Bool
    }

    static func capitalSnapshot(_ day: FinancialDate, in snapshot: NativeOverviewSnapshot) -> CapitalSnapshot? {
        let history = NativeNetWorthHistory(points: snapshot.capital.monthly, today: snapshot.query.today)
        guard let row = history.rows.first(where: { $0.date == day }),
            let point = snapshot.capital.monthly.first(where: { $0.date == day })
        else { return nil }
        return CapitalSnapshot(point: point, change: row.change, isCurrent: row.isCurrent)
    }

    static func selector(
        for category: NativeOverviewCategory, scope: OverviewRoute.Scope
    ) -> OverviewRoute.CategorySelector {
        .init(categoryID: category.categoryID?.rawValue, isOther: category.isOther, scope: scope)
    }
}
