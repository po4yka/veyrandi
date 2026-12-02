public import VeyrandiCore

public enum NativeLongevityOverview {
    public static let tiles: Set<DashboardBlockKind> = [.week, .topSpending, .netWorth, .liabilities, .assets, .goals]

    public static func shown(_ blocks: [DashboardBlock], available: Bool) -> [DashboardBlock] {
        available ? blocks : blocks.filter { $0.kind != .dayCount }
    }

    public static func addable(_ kinds: [DashboardBlockKind], available: Bool) -> [DashboardBlockKind] {
        available ? kinds : kinds.filter { $0 != .dayCount }
    }

    public static func withFirstEstimate(
        _ blocks: [DashboardBlock], available: Bool, offered: Bool
    ) -> [DashboardBlock]? {
        guard available, !offered, !blocks.contains(where: { $0.kind == .dayCount }) else { return nil }
        var index = min(1, blocks.count)
        while index < blocks.count, tiles.contains(blocks[index].kind) { index += 1 }
        var next = blocks
        next.insert(DashboardBlock(kind: .dayCount), at: index)
        return next
    }
}
