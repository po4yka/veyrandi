#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    extension NativeOverviewTile {
        var factRow: some View {
            NavigationLink(value: route) {
                let label = VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: title).font(Font.allo(.body)).foregroundStyle(.primary)
                    rowCaption
                }
                let figure = HStack(spacing: 12) {
                    if emptySentence == nil {
                        LumenMoneyText(
                            money: amount, currency: snapshot.query.reportingCurrency, size: .row,
                            signed: kind == .netWorth, estimated: estimated, time: amountTime
                        )
                        .frostOnShow(hidden: hidden)
                        .foregroundStyle(.primary)
                        .accessibilityIdentifier("native.overview.tile." + kind.overviewID + ".amount")
                    }
                    Image(systemName: "chevron.forward").font(Font.allo(.footnote))
                        .foregroundStyle(OverviewColors.secondaryLabel).accessibilityHidden(true)
                }
                Group {
                    if dynamicTypeSize.isAccessibilitySize {
                        VStack(alignment: .leading, spacing: 8) {
                            label
                            figure
                        }
                    } else {
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            label
                            Spacer(minLength: 8)
                            figure
                        }
                    }
                }
                .padding(.vertical, 8).frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("native.overview.tile." + kind.overviewID)
        }

        @ViewBuilder var rowCaption: some View {
            if let emptySentence {
                Text.shell(emptySentence).font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
                    .fixedSize(horizontal: false, vertical: true)
            } else if kind == .netWorth {
                scopeCaption
            } else if kind == .liabilities, !hidden {
                if let change = snapshot.capital.liabilityChange { liabilityChange(change) }
                nextPayment
            } else if kind == .goals, !hidden {
                Text(
                    verbatim: OverviewPresentation.percentage(
                        snapshot.firstGoal?.compactPercent, locale: locale, compact: true)
                )
                .font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
            }
        }

        var weekRange: String {
            guard let first = NativeFinancialDay.display(weekPeriod.start),
                let last = NativeFinancialDay.display(weekPeriod.end),
                Calendar(identifier: .gregorian).component(.year, from: first)
                    == Calendar(identifier: .gregorian).component(.year, from: last)
            else { return OverviewPresentation.period(weekPeriod, locale: locale) }
            return Date.IntervalFormatStyle(locale: locale, calendar: locale.calendar).month(.abbreviated).day().format(
                first..<last)
        }

        @ViewBuilder var nextPayment: some View {
            if let next = nextDebtPayment, let date = NativeFinancialDay.display(next.date) {
                let time = figures.text(next.amount, on: snapshot.query.today, as: .cost, estimated: false)
                let amount = time?.shown ?? Localizer(locale: locale).money(next.amount)
                let day = date.formatted(.dateTime.shown(in: locale).day().month())
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Image(systemName: "calendar").foregroundStyle(OverviewColors.secondaryLabel)
                        .accessibilityHidden(true)
                    Text.shell("Next payment \(amount) on \(day)")
                        .foregroundStyle(OverviewColors.secondaryLabel)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityLabel(Text.shell("Next payment \(time?.spoken ?? amount) on \(day)"))
                        .accessibilityIdentifier("native.overview.tile.liabilities.next")
                }
                .font(Font.allo(.footnote))
            }
        }

    }
#endif
