#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The Snapshots list of the Net worth detail: the list equivalent of the history chart (DESIGN.md section 5,
    /// Planning and Capital screens). One row for each month-end snapshot and today, in date order, with its kind
    /// and its net worth; an incomplete snapshot says Unavailable. A row opens the detail of its snapshot and
    /// selects the same snapshot as the chart mark, when the chart has a mark for it. The caller's `open` pushes the
    /// detail, which is a route that names the day.
    struct NativeNetWorthSnapshotsSection: View {
        let history: NativeNetWorthHistory
        @Binding var selection: FinancialDate?
        let open: (FinancialDate) -> Void
        let focus: AccessibilityFocusState<Bool>.Binding

        var body: some View {
            // Without a snapshot the chart section already says so, and an empty list adds nothing.
            if !history.rows.isEmpty {
                Section {
                    ForEach(Array(history.rows.enumerated()), id: \.element.id) { index, row in
                        NativeNetWorthSnapshotRow(row: row, isSelected: row.date == selection) {
                            if row.isComplete { selection = row.date }
                            open(row.date)
                        }
                        .lumenListRow(.init(index: index, count: history.rows.count))
                    }
                } header: {
                    Text.shell("Snapshots").accessibilityFocused(focus).foregroundStyle(OverviewColors.secondaryLabel)
                }
            }
        }
    }

    /// One snapshot of the list. The row reads its date, its kind, and its amount; a selected snapshot says so.
    struct NativeNetWorthSnapshotRow: View {
        let row: NativeNetWorthHistory.Row
        let isSelected: Bool
        let action: () -> Void
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            Button(action: action) {
                HStack(spacing: 8) {
                    content
                    Image(systemName: "chevron.forward").font(.caption.bold())
                        .foregroundStyle(OverviewColors.secondaryLabel).accessibilityHidden(true)
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
            .accessibilityIdentifier("native.chart.netWorthHistory.list.row." + identifier)
        }

        /// The date of the snapshot, so a UI test finds one row.
        private var identifier: String {
            String(format: "%04d-%02d-%02d", row.date.year, row.date.month, row.date.day)
        }

        private var content: some View {
            let layout =
                textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
            return layout {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: NativeNetWorthHistoryText.date(row.date, locale: locale))
                        .font(isSelected ? .body.bold() : .body).foregroundStyle(Color.primary)
                    Text(verbatim: NativeNetWorthHistoryText.status(isCurrent: row.isCurrent, locale: locale))
                        .font(.caption).foregroundStyle(OverviewColors.secondaryLabel)
                }
                if !textSize.isAccessibilitySize { Spacer(minLength: 8) }
                OverviewAmount(money: row.netWorth, estimated: row.isEstimated)
            }
        }
    }

    /// The figures of one snapshot, as the Capital projection reports them. A `nil` figure is unavailable.
    struct NativeNetWorthSnapshotFigures: Hashable {
        let date: FinancialDate
        let assets: Money?
        let liabilities: Money?
        let netWorth: Money?
        /// The change since the previous snapshot of the history; unavailable for the first snapshot and across a
        /// gap, as in the chart readout.
        let change: Money?
        let isEstimated: Bool

        init(
            date: FinancialDate, assets: Money?, liabilities: Money?, netWorth: Money?, change: Money?,
            isEstimated: Bool
        ) {
            self.date = date
            self.assets = assets
            self.liabilities = liabilities
            self.netWorth = netWorth
            self.change = change
            self.isEstimated = isEstimated
        }

        init(_ point: NativeOverviewCapitalPoint, change: Money?) {
            self.init(
                date: point.date, assets: point.assets, liabilities: point.liabilities, netWorth: point.netWorth,
                change: change, isEstimated: point.isEstimated)
        }
    }

    /// The detail of one snapshot: the date as the title, its kind, and the figures of Assets, Liabilities, Net
    /// worth, and Change, each unavailable when the snapshot is incomplete. A chart mark and a list row open it.
    struct NativeNetWorthSnapshotDetail: View {
        let figures: NativeNetWorthSnapshotFigures
        let isCurrent: Bool
        @Environment(\.locale) private var locale

        var body: some View {
            List {
                Section {
                    figure("Assets", money: figures.assets)
                    figure("Liabilities", money: figures.liabilities)
                    figure("Net worth", money: figures.netWorth)
                    figure("Change", money: figures.change, signed: true)
                } header: {
                    Text(verbatim: NativeNetWorthHistoryText.status(isCurrent: isCurrent, locale: locale))
                        .foregroundStyle(OverviewColors.secondaryLabel)
                }
                .lumenListRows()
            }
            .navigationTitle(Text(verbatim: NativeNetWorthHistoryText.date(figures.date, locale: locale)))
            .toolbarTitleDisplayMode(.inline)
            .accessibilityIdentifier("native.chart.netWorthHistory.detail.page")
            .lumenPage()
        }

        private func figure(_ key: LocalizedStringKey, money: Money?, signed: Bool = false) -> some View {
            LabeledContent {
                OverviewAmount(money: money, signed: signed, estimated: figures.isEstimated)
            } label: {
                Text.shell(key)
            }
        }
    }
#endif
