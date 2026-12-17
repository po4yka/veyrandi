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
        @Environment(\.locale) private var locale

        nonisolated static func names(firstWeekday: Int, locale: Locale) -> [String] {
            var calendar = Calendar(identifier: .gregorian)
            calendar.locale = locale
            let names = calendar.veryShortStandaloneWeekdaySymbols
            return (0..<7).map { names[(firstWeekday - 1 + $0) % 7] }
        }

        var body: some View {
            let names = Self.names(firstWeekday: firstWeekday, locale: locale)
            ForEach(names.indices, id: \.self) { index in
                Text(verbatim: names[index]).font(.caption).foregroundStyle(Lumen.secondaryInk).frame(
                    maxWidth: .infinity
                )
                .accessibilityHidden(true)
            }
        }
    }

    private struct NativeCalendarDayTileStyle: ButtonStyle {
        func makeBody(configuration: Configuration) -> some View {
            configuration.label.opacity(configuration.isPressed ? 0.6 : 1)
        }
    }

    struct NativeCalendarDayTile: View {
        let day: NativePlannedDay
        let today: FinancialDate
        let isSelected: Bool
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
            .buttonStyle(NativeCalendarDayTileStyle())
            .disabled(isDisabled)
            .accessibilityLabel(Text(verbatim: inWindow ? text.tileLabel(day, today: today) : text.date(day.date)))
            .accessibilityAddTraits(isSelected ? .isSelected : [])
            .accessibilityIdentifier("native.calendar.tile.\(NativeSubscriptionPlan.dayKey(day.date))")
        }

        private var stackedLabel: some View {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    if let date = NativeFinancialDay.display(day.date) {
                        Text(date, format: .dateTime.weekday(.abbreviated).day().month(.abbreviated).locale(locale))
                            .font(.subheadline.weight(isToday ? .semibold : .regular))
                    }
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
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(fill)
                if let first = day.items.first {
                    NativeEntityMark(identity: first.identity, form: .disc).padding(.bottom, 8)
                }
                VStack {
                    Spacer(minLength: 0)
                    HStack(alignment: .bottom) {
                        if day.items.count > 1 {
                            Text(verbatim: "+\(day.items.count - 1)").font(.caption2.weight(.semibold))
                                .foregroundStyle(Lumen.secondaryInk)
                        }
                        Spacer(minLength: 0)
                        number
                    }
                }
                .padding(4)
                if isSelected {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.55), lineWidth: 2)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 56)
            .scaleEffect(1 - compact * 0.10, anchor: .top)
            .contentShape(.rect)
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
        }

        private var fill: AnyShapeStyle {
            if isDisabled { return AnyShapeStyle(.clear) }
            guard !hidden, let first = day.items.first else { return AnyShapeStyle(.fill.tertiary) }
            return NativeEntityStyle(first.identity).tile
        }

        private var number: some View {
            Text(verbatim: String(day.date.day))
                .font(.caption.weight(.medium).monospacedDigit())
                .foregroundStyle(
                    isToday
                        ? AnyShapeStyle(.background)
                        : AnyShapeStyle(Lumen.secondaryInk)
                )
                .padding(.horizontal, isToday ? 4 : 0)
                .background { if isToday { Capsule().fill(.tint) } }
        }
    }
#endif
