import Foundation
public import VeyrandiCore

public enum NativeEntryCategoryChips {
    public static let count = 6
    public static let periodDays = 90

    public static func chips(
        for kind: NativeEntryKind, in book: LedgerBook, today: FinancialDate,
        excluding edited: EntityID<LedgerEvent>? = nil
    ) -> [VeyrandiCore.Category] {
        let purpose: ComponentPurpose = kind == .transfer ? .expense : kind.purpose
        let allowed = book.catalog.categories.filter {
            $0.metadata.state.isActive
                && $0.applicability.permits(purpose, direction: kind.isIncoming ? .incoming : .outgoing)
        }
        var uses: [EntityID<VeyrandiCore.Category>: Int] = [:]
        for event in book.eventRows
        where event.metadata.state.isActive && event.id != edited
            && (0..<periodDays).contains(event.dates.financialDate.days(to: today))
        {
            for split in event.content.classifications { if let id = split.category?.id { uses[id, default: 0] += 1 } }
        }
        let ranked = allowed.sorted { left, right in
            let (first, second) = (uses[left.id] ?? 0, uses[right.id] ?? 0)
            if first != second { return first > second }
            return left.name.localizedStandardCompare(right.name) == .orderedAscending
        }
        return ranked.prefix(count).sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}
