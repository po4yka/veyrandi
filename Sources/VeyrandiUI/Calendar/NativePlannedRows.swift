#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The occurrence that a planned row opens in a sheet.
    struct NativeOccurrenceRoute: Identifiable, Hashable {
        let plan: EntityID<RepeatingPayment>
        let slot: FinancialDate
        var id: Self { self }
    }

    /// Where a planned row goes: a payment opens its occurrence, a charge the page of its subscription.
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

    /// The occurrence sheet with its own stack and Close, for a row outside the rule sheet.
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

    /// One Section for each day that holds an item, with the sum of the day in its header. The Section carries the
    /// date as its scroll id, and its header takes accessibility focus when a day tile selects it.
    struct NativePlannedDaySections: View {
        let groups: [NativePlannedDay]
        let today: FinancialDate
        var focus: AccessibilityFocusState<FinancialDate?>.Binding
        let open: (NativePlannedItem) -> Void
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        private var text: NativePlannedText { .init(locale: locale, hidden: hidden) }

        var body: some View {
            ForEach(groups) { group in
                Section {
                    ForEach(group.items) { item in
                        Button {
                            open(item)
                        } label: {
                            row(item)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text(verbatim: text.accessibilityLabel(item, today: today)))
                        .accessibilityIdentifier("native.planned.row.\(item.id)")
                    }
                } header: {
                    NativePlannedAmountRow {
                        Text(verbatim: text.date(group.date))
                    } amount: {
                        if let total = text.total(group) { Text(verbatim: total).monospacedDigit() }
                    }
                    .foregroundStyle(Lumen.secondaryInk)
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused(focus, equals: group.date)
                    .accessibilityIdentifier("native.planned.day.\(NativeSubscriptionPlan.dayKey(group.date))")
                }
                .id(group.date)
            }
        }

        private func row(_ item: NativePlannedItem) -> some View {
            HStack(spacing: 12) {
                NativeEntityMark(identity: item.identity, form: .ring)
                NativePlannedAmountRow {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: text.name(item))
                        if let detail = text.detail(item, today: today) {
                            Text(verbatim: detail).font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                } amount: {
                    Text(verbatim: text.amount(item)).monospacedDigit()
                }
            }
            .contentShape(.rect)
        }
    }

    /// The weekday initials over seven columns, in the order of the week start.
    /// A name with its amount at the end of the line. At an accessibility text size the amount goes under the name,
    /// so that the digits of the amount stay on one line.
    struct NativePlannedAmountRow<Name: View, Amount: View>: View {
        @ViewBuilder let name: Name
        @ViewBuilder let amount: Amount
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            if textSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 4) {
                    name
                    amount
                }
            } else {
                HStack(alignment: .firstTextBaseline) {
                    name
                    Spacer()
                    amount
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
                Text(verbatim: names[index]).font(.caption).foregroundStyle(.secondary).frame(maxWidth: .infinity)
                    .accessibilityHidden(true)
            }
        }
    }

    /// One day of the Planned grid and the week strip. A day with an item takes the tile color of its first item and
    /// holds one disc and a `+N` count; the number sits small in the corner. In hidden mode the fill and the disc are
    /// neutral, so the schedule stays and the category does not show.
    struct NativeCalendarDayTile: View {
        let day: NativePlannedDay
        let today: FinancialDate
        let isSelected: Bool
        let select: () -> Void
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        private var isToday: Bool { day.date == today }
        /// A past day with nothing planned cannot be selected; a past day that holds an item stays active.
        private var isDisabled: Bool { day.date < today && day.items.isEmpty }

        var body: some View {
            Button(action: select) {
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
                                    .foregroundStyle(.secondary)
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
                .contentShape(.rect)
                // The seven columns keep their width at any text size; the label carries the day, count, and sum.
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
            }
            .buttonStyle(.plain)
            .disabled(isDisabled)
            .accessibilityLabel(
                Text(verbatim: NativePlannedText(locale: locale, hidden: hidden).tileLabel(day, today: today))
            )
            .accessibilityAddTraits(isSelected ? .isSelected : [])
            .accessibilityIdentifier("native.calendar.tile.\(NativeSubscriptionPlan.dayKey(day.date))")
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
                        ? AnyShapeStyle(.background) : isDisabled ? AnyShapeStyle(.tertiary) : AnyShapeStyle(.secondary)
                )
                .padding(.horizontal, isToday ? 4 : 0)
                .background { if isToday { Capsule().fill(.tint) } }
        }
    }
#endif
