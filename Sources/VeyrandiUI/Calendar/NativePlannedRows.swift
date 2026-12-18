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

    struct NativePlannedDaySections: View {
        let groups: [NativePlannedDay]
        var showsSingleTotal = true
        let today: FinancialDate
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
            ForEach(groups) { group in
                Section {
                    ForEach(group.items) { item in
                        Button {
                            open(item)
                        } label: {
                            row(item, text: text)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text(verbatim: text.accessibilityLabel(item, today: today)))
                        .accessibilityIdentifier("native.planned.row.\(item.id)")
                    }
                } header: {
                    NativePlannedAmountRow {
                        Text(verbatim: text.date(group.date))
                    } amount: {
                        if showsSingleTotal || group.items.count > 1, let total = text.total(group) {
                            Text(verbatim: total).monospacedDigit()
                                .accessibilityLabel(Text(verbatim: text.spokenTotal(group) ?? total))
                        }
                    }
                    .foregroundStyle(Lumen.secondaryInk)
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused(focus, equals: group.date)
                    .accessibilityIdentifier("native.planned.day.\(NativeSubscriptionPlan.dayKey(group.date))")
                    .id(group.date)
                }
            }
        }

        private func row(_ item: NativePlannedItem, text: NativePlannedText) -> some View {
            HStack(spacing: 12) {
                NativeEntityMark(identity: item.identity, form: .ring)
                NativePlannedAmountRow {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: text.name(item))
                        if let detail = text.detail(item, today: today) {
                            Text(verbatim: detail).font(.footnote).foregroundStyle(Lumen.secondaryInk)
                        }
                    }
                } amount: {
                    Text(verbatim: text.amount(item)).monospacedDigit()
                }
            }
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
        var abbreviated = false
        @Environment(\.locale) private var locale

        nonisolated static func names(firstWeekday: Int, locale: Locale, abbreviated: Bool = false) -> [String] {
            var calendar = Calendar(identifier: .gregorian)
            calendar.locale = locale
            let names =
                abbreviated
                ? calendar.shortStandaloneWeekdaySymbols.map { String($0.prefix(2)).capitalized(with: locale) }
                : calendar.veryShortStandaloneWeekdaySymbols
            return (0..<7).map { names[(firstWeekday - 1 + $0) % 7] }
        }

        var body: some View {
            let names = Self.names(firstWeekday: firstWeekday, locale: locale, abbreviated: abbreviated)
            ForEach(names.indices, id: \.self) { index in
                Text(verbatim: names[index]).font(.footnote).foregroundStyle(Lumen.secondaryInk)
                    .lineLimit(1).frame(maxWidth: .infinity)
                    .accessibilityHidden(true)
            }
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
                    HStack(spacing: gap) {
                        NativeWeekdayHeader(firstWeekday: firstWeekday, abbreviated: true)
                    }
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
                        Text(date, format: .dateTime.weekday(.abbreviated).day().month(.abbreviated).locale(locale))
                            .font(.subheadline.weight(isToday || isSelected ? .medium : .regular))
                    }
                    if isToday { Text.shell("Today").font(.footnote) }
                    if !day.items.isEmpty {
                        Text.shell("\(day.items.count) planned items").font(.footnote)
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
