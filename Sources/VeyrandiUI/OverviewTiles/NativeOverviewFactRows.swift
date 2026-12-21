#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewFactRows: View {
        let kinds: [DashboardBlockKind]
        let snapshot: NativeOverviewSnapshot
        let addGoal: () -> Void

        var body: some View {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(kinds.enumerated()), id: \.element) { index, kind in
                    if index > 0 { Divider() }
                    NativeOverviewTile(kind: kind, snapshot: snapshot, addGoal: addGoal, asRow: true)
                }
            }
            .lumenCard(padding: 16)
        }
    }

    struct NativeOverviewTileRun: View {
        let run: [DashboardBlock]
        let snapshot: NativeOverviewSnapshot
        let minimumWidth: CGFloat
        let maximumColumns: Int
        let singleColumn: Bool
        let addGoal: () -> Void

        var body: some View {
            let facts = run.filter { $0.kind.isFactRow }
            let tiles = run.filter { !$0.kind.isFactRow }
            VStack(alignment: .leading, spacing: Lumen.cardGap) {
                if !tiles.isEmpty {
                    NativeOverviewTileLayout(
                        minimumWidth: minimumWidth, maximumColumns: maximumColumns, singleColumn: singleColumn
                    ) {
                        ForEach(tiles, id: \.kind) { tile in
                            NativeOverviewTile(kind: tile.kind, snapshot: snapshot, addGoal: addGoal)
                                .lumenEntrance()
                        }
                    }
                }
                if !facts.isEmpty {
                    NativeOverviewFactRows(kinds: facts.map(\.kind), snapshot: snapshot, addGoal: addGoal)
                        .lumenEntrance()
                }
            }
        }
    }
#endif
