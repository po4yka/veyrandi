#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Synthetic snapshots in EUR; today is 24 September 2026. The month ends of June to August hold net worth
    /// 8420.00, 8760.00, and 8983.22 and today holds 11059.00 (assets 12979.00, liabilities 1920.00, change
    /// 2075.78 since August). July is a second history with no June value, so June says Unavailable. The
    /// August snapshot is the selected one in the first preview.
    private typealias Row = NativeNetWorthHistory.Row

    private enum SnapshotsPreviewFixture {
        static func day(_ month: Int, _ day: Int) -> FinancialDate? {
            try? FinancialDate(year: 2026, month: month, day: day)
        }

        static func money(_ amount: String?) -> Money? { amount.flatMap { try? Money($0, currency: .eur) } }

        static func row(_ month: Int, _ dayOfMonth: Int, _ amount: String?, current: Bool = false) -> Row? {
            day(month, dayOfMonth).map {
                Row(date: $0, netWorth: money(amount), change: nil, isEstimated: false, isCurrent: current)
            }
        }

        static var history: NativeNetWorthHistory {
            NativeNetWorthHistory(
                rows: [
                    row(6, 30, "8420.00"), row(7, 31, "8760.00"), row(8, 31, "8983.22"),
                    row(9, 24, "11059.00", current: true),
                ].compactMap { $0 })
        }

        static var missingJune: NativeNetWorthHistory {
            NativeNetWorthHistory(
                rows: [
                    row(6, 30, nil), row(7, 31, "8760.00"), row(8, 31, "8983.22"),
                    row(9, 24, "11059.00", current: true),
                ].compactMap { $0 })
        }

        static var figures: NativeNetWorthSnapshotFigures? {
            day(9, 24).map {
                NativeNetWorthSnapshotFigures(
                    date: $0, assets: money("12979.00"), liabilities: money("1920.00"), netWorth: money("11059.00"),
                    change: money("2075.78"), isEstimated: false)
            }
        }

        static var unavailable: NativeNetWorthSnapshotFigures? {
            day(6, 30).map {
                NativeNetWorthSnapshotFigures(
                    date: $0, assets: nil, liabilities: nil, netWorth: nil, change: nil, isEstimated: false)
            }
        }
    }

    private struct SnapshotsPreviewHost: View {
        let history: NativeNetWorthHistory
        @State private var selection: FinancialDate? = SnapshotsPreviewFixture.day(8, 31)
        @AccessibilityFocusState private var focus: Bool

        var body: some View {
            List {
                NativeNetWorthSnapshotsSection(history: history, selection: $selection, open: { _ in }, focus: $focus)
            }
        }
    }

    #Preview("Snapshots, August selected") {
        SnapshotsPreviewHost(history: SnapshotsPreviewFixture.history)
    }

    #Preview("Snapshots, June unavailable") {
        SnapshotsPreviewHost(history: SnapshotsPreviewFixture.missingJune)
    }

    #Preview("Snapshots, hidden") {
        SnapshotsPreviewHost(history: SnapshotsPreviewFixture.history).environment(\.amountsHidden, true)
    }

    #Preview("Snapshots, Russian") {
        SnapshotsPreviewHost(history: SnapshotsPreviewFixture.history)
            .environment(\.locale, Locale(identifier: "ru_RU"))
    }

    #Preview("Snapshots, accessibility size") {
        SnapshotsPreviewHost(history: SnapshotsPreviewFixture.history)
            .environment(\.dynamicTypeSize, .accessibility3)
    }

    #Preview("Snapshots, iPad width", traits: .fixedLayout(width: 834, height: 360)) {
        SnapshotsPreviewHost(history: SnapshotsPreviewFixture.history)
    }

    #Preview("Snapshot detail") {
        NavigationStack {
            if let figures = SnapshotsPreviewFixture.figures {
                NativeNetWorthSnapshotDetail(figures: figures, isCurrent: true)
            }
        }
    }

    #Preview("Snapshot detail, unavailable") {
        NavigationStack {
            if let figures = SnapshotsPreviewFixture.unavailable {
                NativeNetWorthSnapshotDetail(figures: figures, isCurrent: false)
            }
        }
    }

    #Preview("Snapshot detail, hidden, Russian") {
        NavigationStack {
            if let figures = SnapshotsPreviewFixture.figures {
                NativeNetWorthSnapshotDetail(figures: figures, isCurrent: true)
            }
        }
        .environment(\.amountsHidden, true).environment(\.locale, Locale(identifier: "ru_RU"))
    }
#endif
