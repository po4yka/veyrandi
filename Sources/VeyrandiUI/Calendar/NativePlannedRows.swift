#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeOccurrenceRoute: Identifiable, Hashable {
        let plan: EntityID<RepeatingPayment>
        let slot: FinancialDate
        var id: Self { self }
    }

    enum NativePlannedDestination: Hashable {
        case occurrence(NativeOccurrenceRoute)
        case page(ShellRoute)

        init(source: NativePlannedItem.Source, root: RootDestination, spaceID: UUID) {
            switch source {
            case .payment(let plan, let slot):
                self = .occurrence(.init(plan: plan, slot: slot))
            case .subscription(let owner):
                self = .page(.subscription(root: root, spaceID: spaceID, ownerID: owner.rawValue))
            }
        }
    }

    struct NativeOccurrenceRouteSheet: View {
        let route: NativeOccurrenceRoute
        @Environment(\.dismiss) private var dismiss

        var body: some View {
            NavigationStack {
                NativeOccurrenceSheet(plan: route.plan, slot: route.slot)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button {
                                dismiss()
                            } label: {
                                Text.shell("Close")
                            }
                            .accessibilityIdentifier("native.occurrence.close")
                        }
                    }
            }
        }
    }

    struct NativePlannedDaysCard: View {
        let groups: [NativePlannedDay]
        let today: FinancialDate
        var showsMonths = true
        var focus: AccessibilityFocusState<FinancialDate?>.Binding
        let open: (NativePlannedItem) -> Void
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(NativeLedgerSession.self) private var ledger
        @Figures private var figures

        var body: some View {
            let text = NativePlannedText(
                locale: locale, hidden: hidden, figures: figures, today: today,
                numbers: NativePlanNumbers(hidden ? ledger.book?.planning : nil))
            Section {
                ForEach(groups) { group in
                    NativePlannedDayRow(
                        day: group, showsMonth: showsMonths && group.startsMonth(in: groups, after: today),
                        today: today,
                        text: text, focus: focus, open: open
                    )
                    .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
                    .lumenRowID(group.date)
                }
            }
        }
    }

    extension NativePlannedDay {
        func startsMonth(in groups: [NativePlannedDay], after today: FinancialDate) -> Bool {
            date.month != today.month && groups.first { $0.date.month == date.month }?.date == date
        }
    }

    struct NativePlannedDayRow: View {
        let day: NativePlannedDay
        let showsMonth: Bool
        let today: FinancialDate
        let text: NativePlannedText
        var identifier = "native.planned"
        var focus: AccessibilityFocusState<FinancialDate?>.Binding
        let open: (NativePlannedItem) -> Void
        @Environment(\.dynamicTypeSize) private var textSize
        @ScaledMetric(relativeTo: .body) private var dateWidth: CGFloat = 36

        var body: some View {
            let layout =
                textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
            layout {
                date
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(day.items) { item in
                        Button {
                            open(item)
                        } label: {
                            row(item)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text(verbatim: text.accessibilityLabel(item, today: today)))
                        .accessibilityIdentifier("\(identifier).row.\(item.id)")
                    }
                    if day.items.count > 1, let total = text.spokenTotal(day) {
                        Text(verbatim: text.figure(day)).font(Font.allo(.footnote)).monospacedDigit()
                            .foregroundStyle(Lumen.secondaryInk)
                            .accessibilityLabel(Text(verbatim: total))
                    }
                }
            }
        }

        private var date: some View {
            Group {
                if textSize.isAccessibilitySize {
                    Text(verbatim: text.date(day.date)).font(Font.allo(.body, weight: .medium))
                } else {
                    VStack(spacing: 4) {
                        Text(verbatim: String(day.date.day)).font(Font.allo(.body, weight: .medium)).monospacedDigit()
                        Text(verbatim: text.weekday(day.date)).font(Font.allo(.footnote))
                            .foregroundStyle(Lumen.secondaryInk)
                        if showsMonth {
                            Text(verbatim: text.month(day.date)).font(Font.allo(.footnote))
                                .foregroundStyle(Lumen.secondaryInk)
                        }
                    }
                    .lineLimit(1).fixedSize()
                    .frame(minWidth: dateWidth, minHeight: 44)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: text.date(day.date)))
            .accessibilityAddTraits(.isHeader)
            .accessibilityFocused(focus, equals: day.date)
            .accessibilityIdentifier("\(identifier).day.\(NativeSubscriptionPlan.dayKey(day.date))")
        }

        private func row(_ item: NativePlannedItem) -> some View {
            HStack(spacing: 12) {
                NativeEntityMark(identity: item.identity, form: .ring)
                NativePlannedAmountRow {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: text.name(item))
                        if let detail = text.detail(item, today: today) {
                            Text(verbatim: detail).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                        }
                    }
                } amount: {
                    if !text.hidden { Text(verbatim: text.amount(item)).monospacedDigit() }
                }
            }
            .frame(minHeight: 44)
            .contentShape(.rect)
        }
    }

    struct NativePlannedAmountRow<Name: View, Amount: View>: View {
        @ViewBuilder let name: Name
        @ViewBuilder let amount: Amount
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            if textSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 4) {
                    name
                    amount.fittedFigure()
                }
            } else {
                HStack(alignment: .firstTextBaseline) {
                    name
                    Spacer()
                    amount.fixedSize(horizontal: true, vertical: true)
                }
            }
        }
    }

    struct NativeWeekdayHeader: View {
        let firstWeekday: Int
        let spacing: CGFloat
        @Environment(\.locale) private var locale

        var body: some View {
            let names = LumenWeekday.names(firstWeekday: firstWeekday, locale: locale, abbreviated: true)
            let spoken = LumenWeekday.spokenNames(firstWeekday: firstWeekday, locale: locale)
            HStack(spacing: spacing) {
                ForEach(names.indices, id: \.self) { index in
                    Text(verbatim: names[index]).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                        .lineLimit(1).frame(maxWidth: .infinity)
                        .accessibilityLabel(Text(verbatim: spoken[index]))
                }
            }
            .accessibilityElement(children: .combine)
        }
    }

    struct NativeCalendarColumns<Day, Cell: View>: View {
        let days: [Day]
        let firstWeekday: Int
        let selected: FinancialDate?
        var blanks = 0
        @ViewBuilder let cell: (Day, Bool, Namespace.ID) -> Cell
        @Environment(\.dynamicTypeSize) private var size
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Namespace private var indicator
        @State private var width: CGFloat = 350

        var body: some View {
            let stacked = size.isAccessibilitySize || width < LumenCalendarTileMetrics.minimumWidth
            let gap = LumenCalendarTileMetrics.gap(width: width)
            VStack(spacing: 6) {
                if stacked {
                    ForEach(days.indices, id: \.self) { index in
                        cell(days[index], true, indicator)
                    }
                } else {
                    NativeWeekdayHeader(firstWeekday: firstWeekday, spacing: gap)
                    ForEach(0..<((blanks + days.count + 6) / 7), id: \.self) { row in
                        HStack(spacing: gap) {
                            ForEach(0..<7, id: \.self) { column in
                                let index = row * 7 + column - blanks
                                if days.indices.contains(index) {
                                    cell(days[index], false, indicator)
                                } else {
                                    Color.clear.frame(height: 1).accessibilityHidden(true)
                                }
                            }
                        }
                    }
                }
            }
            .animation(reduceMotion || stacked ? nil : Motion.settle(Motion.short), value: selected)
            .frame(maxWidth: stacked ? .infinity : LumenCalendarTileMetrics.maximumWidth)
            .frame(maxWidth: .infinity)
            .fixedSize(horizontal: false, vertical: true)
            .onGeometryChange(for: CGFloat.self, of: \.size.width) { width = $0 }
        }
    }

    struct NativeCalendarDayTile: View {
        let day: NativePlannedDay
        let today: FinancialDate
        let isSelected: Bool
        var indicator: Namespace.ID?
        var stacked = false
        var compact: CGFloat = 0
        var inWindow = true
        let select: () -> Void
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures

        private var isToday: Bool { day.date == today }
        private var isDisabled: Bool { !inWindow || (day.date < today && day.items.isEmpty) }

        var body: some View {
            let text = NativePlannedText(locale: locale, hidden: hidden, figures: figures, today: today)
            Button(action: select) {
                if stacked {
                    stackedLabel
                } else {
                    gridLabel
                }
            }
            .buttonStyle(LumenCalendarPress(stacked: stacked))
            .disabled(isDisabled)
            .accessibilityLabel(Text(verbatim: inWindow ? text.tileLabel(day, today: today) : text.date(day.date)))
            .accessibilityAddTraits(isSelected ? .isSelected : [])
            .accessibilityIdentifier("native.calendar.tile.\(NativeSubscriptionPlan.dayKey(day.date))")
        }

        private var stackedLabel: some View {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    if let date = NativeFinancialDay.display(day.date) {
                        Text(date, format: .dateTime.weekday(.abbreviated).day().month(.abbreviated).shown(in: locale))
                            .font(Font.allo(.subheadline, weight: isToday || isSelected ? .medium : .regular))
                    }
                    if isToday { Text.shell("Today").font(Font.allo(.footnote)) }
                    if !day.items.isEmpty {
                        Text.shell("\(day.items.count) planned items").font(Font.allo(.footnote))
                            .monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                if isSelected { Image(systemName: "checkmark") }
            }
            .foregroundStyle(
                isToday
                    ? AnyShapeStyle(.tint) : isDisabled ? AnyShapeStyle(Lumen.secondaryInk) : AnyShapeStyle(.primary)
            )
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(.rect)
        }

        private var gridLabel: some View {
            let category = hidden ? nil : day.items.first.map { NativeEntityStyle($0.identity).tile }
            return LumenCalendarTile(
                date: day.date, today: isToday, selected: isSelected, indicator: indicator,
                enabled: !isDisabled, category: category, compact: compact
            ) { diameter in
                LumenCalendarPayments(day: day, diameter: diameter)
            }
        }
    }
#endif
