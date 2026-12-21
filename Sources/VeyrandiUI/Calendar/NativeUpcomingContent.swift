#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeUpcomingWeek: View {
        static let minimumWidth: CGFloat = LumenCalendarTileMetrics.minimumWidth + 16
        let agenda: NativePlannedAgenda
        let selection: FinancialDate
        let width: CGFloat
        let compact: CGFloat
        let text: NativePlannedText
        let select: (FinancialDate) -> Void
        @Environment(\.dynamicTypeSize) private var size
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Namespace private var indicator
        @State private var position = ScrollPosition(idType: Int.self)

        private var stacked: Bool { size.isAccessibilitySize || width < Self.minimumWidth }

        private var weeks: [NativeCalendarWeek] {
            let firstWeekday = NativeCalendarWeekStart.firstWeekday(text.locale)
            return (0...2).compactMap {
                NativeCalendarWeek.ifAvailable(containing: agenda.window.start, firstWeekday: firstWeekday, movedBy: $0)
            }.filter { $0.days.contains(where: agenda.window.contains) }
        }

        var body: some View {
            let pages = weeks
            if stacked {
                VStack(spacing: 4) {
                    ForEach(pages.flatMap(\.days).filter(agenda.window.contains), id: \.self) { day in
                        dayButton(day)
                    }
                }
                .padding(.horizontal, 20)
            } else {
                let margin: CGFloat = width >= Self.minimumWidth + 32 ? 12 : 8
                let gap = LumenCalendarTileMetrics.gap(width: width - margin * 2)
                ScrollView(.horizontal) {
                    HStack(spacing: 0) {
                        ForEach(pages.indices, id: \.self) { index in
                            VStack(spacing: 6) {
                                HStack(spacing: gap) {
                                    NativeWeekdayHeader(
                                        firstWeekday: NativeCalendarWeekStart.firstWeekday(text.locale),
                                        abbreviated: true)
                                }
                                HStack(spacing: gap) {
                                    ForEach(pages[index].days, id: \.self) { day in
                                        dayButton(day)
                                    }
                                }
                                .animation(reduceMotion ? nil : Motion.settle(Motion.short), value: selection)
                            }
                            .frame(maxWidth: LumenCalendarTileMetrics.maximumWidth)
                            .padding(.horizontal, margin)
                            .containerRelativeFrame(.horizontal)
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollIndicators(.hidden)
                .scrollTargetBehavior(.paging)
                .scrollPosition($position)
                .frame(height: 92 - 10 * compact)
                .onAppear {
                    if let index = pages.firstIndex(where: { $0.days.contains(selection) }) {
                        position.scrollTo(id: index, anchor: .leading)
                    }
                }
            }
        }

        @ViewBuilder private func dayButton(_ day: FinancialDate) -> some View {
            if let tile = agenda.groups.first(where: { $0.date == day })
                ?? NativePlannedDay.ifValid(date: day, items: [])
            {
                NativeCalendarDayTile(
                    day: tile, today: agenda.window.start, isSelected: day == selection,
                    indicator: indicator, stacked: stacked, compact: compact, inWindow: agenda.window.contains(day)
                ) { select(day) }
                .accessibilityIdentifier("native.upcoming.day.\(NativeSubscriptionPlan.dayKey(day))")
            }
        }
    }

    struct NativeUpcomingLead: View {
        let item: NativePlannedItem
        let text: NativePlannedText

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                if !text.hidden {
                    Text.shell(item.isIncome ? "Next income" : "Next payment")
                        .font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                }
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) {
                        identity.fixedSize()
                        Spacer(minLength: 0)
                        amount.fixedSize()
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        identity
                        amount
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Lumen.cardPadding)
            .padding(.vertical, 20)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.upcoming.lead")
        }

        private var identity: some View {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: text.name(item)).font(Font.allo(.body, weight: .medium))
                Text(verbatim: text.date(item.date))
                    .font(Font.allo(.footnote)).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
            }
        }

        @ViewBuilder private var amount: some View {
            if !text.hidden {
                if let money = item.amount {
                    let time = text.figures?.text(
                        money, on: text.today.map { min(item.date, $0) },
                        as: item.isIncome ? .income : .cost, estimated: item.isEstimate)
                    LumenMoneyText(
                        money: money, size: .card, signed: item.isIncome, estimated: item.isEstimate, time: time)
                } else {
                    Text(verbatim: text.amount(item)).font(Font.allo(.body))
                }
            }
        }
    }

    struct NativeUpcomingRow: View {
        let item: NativePlannedItem
        let today: FinancialDate
        let text: NativePlannedText
        let showsDivider: Bool
        let open: () -> Void

        var body: some View {
            Button(action: open) {
                HStack(spacing: 12) {
                    NativeEntityMark(identity: item.identity, form: .ring)
                    ViewThatFits(in: .horizontal) {
                        HStack {
                            name.fixedSize()
                            Spacer(minLength: 8)
                            value(.trailing).fixedSize()
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            name
                            value(.leading)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 12)
                    .overlay(alignment: .top) {
                        if showsDivider { Divider() }
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(minHeight: 44)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(verbatim: spoken))
            .accessibilityIdentifier("native.upcoming.row.\(item.id)")
        }

        private var spoken: String {
            if text.hidden { return text.name(item) + ", " + text.date(item.date) }
            return text.accessibilityLabel(item, today: today) + ", " + text.date(item.date)
        }

        private var name: some View {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: text.name(item)).font(Font.allo(.subheadline))
                if let detail = text.detail(item, today: today) {
                    Text(verbatim: detail).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                }
            }
        }

        private func value(_ alignment: HorizontalAlignment) -> some View {
            VStack(alignment: alignment, spacing: 4) {
                if !text.hidden { Text(verbatim: text.amount(item)).font(Font.allo(.subheadline, weight: .medium)) }
                Text(verbatim: text.shortDate(item.date)).foregroundStyle(Lumen.secondaryInk)
            }
            .font(Font.allo(.footnote)).monospacedDigit()
        }
    }
#endif
