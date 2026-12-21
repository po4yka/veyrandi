#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeNetWorthRangeControl: View {
        @Binding var range: NativeNetWorthHistory.Range
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            if textSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 8) {
                    choice(.recent, key: "3 months", identifier: "recent")
                    choice(.all, key: "All", identifier: "all")
                }
                .accessibilityElement(children: .contain)
                .accessibilityLabel(Text.shell("Net worth history range"))
                .accessibilityIdentifier("native.chart.netWorthHistory.range")
            } else {
                Picker(selection: $range) {
                    Text.shell("3 months").tag(NativeNetWorthHistory.Range.recent)
                    Text.shell("All").tag(NativeNetWorthHistory.Range.all)
                } label: {
                    Text.shell("Net worth history range")
                }
                .pickerStyle(.segmented).accessibilityIdentifier("native.chart.netWorthHistory.range")
            }
        }

        private func choice(
            _ value: NativeNetWorthHistory.Range, key: LocalizedStringKey, identifier: String
        ) -> some View {
            Button {
                range = value
            } label: {
                HStack {
                    Text.shell(key)
                    Spacer()
                    if range == value {
                        Image(systemName: "checkmark").accessibilityHidden(true)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text.shell(key))
            .accessibilityAddTraits(range == value ? .isSelected : [])
            .accessibilityIdentifier("native.chart.netWorthHistory.range." + identifier)
        }
    }

    struct NativeNetWorthComparison: View {
        let history: NativeNetWorthHistory
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize

        private var columns: [GridItem] {
            Array(
                repeating: GridItem(.flexible(), spacing: 16, alignment: .topLeading),
                count: textSize.isAccessibilitySize ? 1 : 2)
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                if history.comparison.isEmpty {
                    Text.shell("No available snapshots")
                } else {
                    LazyVGrid(columns: columns, alignment: .leading, spacing: 12) {
                        ForEach(history.comparison) { row in figure(row) }
                    }
                }
                if history.comparison.count == 1 {
                    Text.shell("The chart needs three calculated net worth values.")
                        .font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
                }
            }
            .accessibilityIdentifier("native.chart.netWorthHistory.comparison")
        }

        private func figure(_ row: NativeNetWorthHistory.Row) -> some View {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: NativeNetWorthHistoryText.date(row.date, locale: locale))
                    .font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
                OverviewAmount(money: row.netWorth, estimated: row.estimates.netWorth)
            }
            .accessibilityElement(children: .combine)
        }
    }
#endif
