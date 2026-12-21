#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeNetWorthSnapshotsSection: View {
        let history: NativeNetWorthHistory
        @Binding var selection: FinancialDate?
        let open: (FinancialDate) -> Void
        let focus: AccessibilityFocusState<Bool>.Binding

        var body: some View {
            if !history.rows.isEmpty {
                Section {
                    ForEach(Array(history.rows.reversed().enumerated()), id: \.element.id) { index, row in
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
                    Image(systemName: "chevron.forward").font(Font.allo(.footnote, weight: .medium))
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
                        .font(Font.allo(.body, weight: isSelected ? .medium : .regular)).foregroundStyle(Color.primary)
                    Text(
                        verbatim: NativeNetWorthHistoryText.status(
                            isCurrent: row.isCurrent, isSaved: row.isSaved, locale: locale)
                    )
                    .font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
                }
                if !textSize.isAccessibilitySize { Spacer(minLength: 8) }
                OverviewAmount(money: row.netWorth, estimated: row.estimates.netWorth)
            }
        }
    }

    struct NativeNetWorthSnapshotFigures: Hashable {
        let date: FinancialDate
        let assets: Money?
        let liabilities: Money?
        let netWorth: Money?
        let change: Money?
        let estimates: CapitalSnapshot.Estimates
        let changeEstimated: Bool

        init(
            date: FinancialDate, assets: Money?, liabilities: Money?, netWorth: Money?, change: Money?,
            estimates: CapitalSnapshot.Estimates, changeEstimated: Bool
        ) {
            self.date = date
            self.assets = assets
            self.liabilities = liabilities
            self.netWorth = netWorth
            self.change = change
            self.estimates = estimates
            self.changeEstimated = change != nil && changeEstimated
        }

        init(_ point: NativeOverviewCapitalPoint, change: Money?) {
            self.init(
                date: point.date, assets: point.assets, liabilities: point.liabilities, netWorth: point.netWorth,
                change: change, estimates: point.estimates, changeEstimated: point.changeEstimated)
        }
    }

    struct NativeNetWorthSnapshotDetail: View {
        let figures: NativeNetWorthSnapshotFigures
        let isCurrent: Bool
        @Environment(\.locale) private var locale

        var body: some View {
            List {
                Section {
                    figure("Assets", money: figures.assets, estimated: figures.estimates.assets)
                    figure("Liabilities", money: figures.liabilities, estimated: figures.estimates.liabilities)
                    figure("Net worth", money: figures.netWorth, estimated: figures.estimates.netWorth)
                    figure("Change", money: figures.change, estimated: figures.changeEstimated, signed: true)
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

        private func figure(_ key: LocalizedStringKey, money: Money?, estimated: Bool, signed: Bool = false)
            -> some View
        {
            LabeledContent {
                OverviewAmount(money: money, signed: signed, estimated: estimated)
            } label: {
                Text.shell(key)
            }
        }
    }
#endif
