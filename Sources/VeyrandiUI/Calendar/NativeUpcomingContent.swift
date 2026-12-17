#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeUpcomingBar: View {
        let compact: CGFloat
        @Environment(\.dismiss) private var dismiss

        var body: some View {
            HStack(spacing: 12) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.backward").font(.title3.weight(.semibold))
                        .frame(width: 44, height: 44)
                        .lumenFloating(in: .circle)
                        .scaleEffect(1 - 0.14 * compact)
                        .contentShape(.circle)
                }
                .accessibilityLabel(Text.shell("Back"))
                .accessibilityIdentifier("native.upcoming.back")
                Text.shell("Upcoming")
                    .font(.headline)
                    .scaleEffect(1 - 0.05 * compact)
                    .frame(maxWidth: .infinity)
                    .accessibilityAddTraits(.isHeader)
                SpaceAvatarButton(destination: .planning)
                    .frame(width: 44, height: 44)
                    .lumenFloating(in: .circle)
                    .scaleEffect(1 - 0.14 * compact)
                    .contentShape(.circle)
            }
            .buttonStyle(.plain)
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            .padding(.horizontal, 16)
            .offset(y: 3 - 9 * compact)
        }
    }

    struct NativeUpcomingWeek: View {
        let agenda: NativePlannedAgenda
        let selection: FinancialDate
        let compact: CGFloat
        let text: NativePlannedText
        let select: (FinancialDate) -> Void
        @Environment(\.dynamicTypeSize) private var size
        @Environment(\.colorSchemeContrast) private var contrast
        @State private var position = ScrollPosition(idType: Int.self)

        private var weeks: [NativeCalendarWeek] {
            let firstWeekday = NativeCalendarWeekStart.firstWeekday(text.locale)
            return (0...2).compactMap {
                NativeCalendarWeek.ifAvailable(containing: agenda.window.start, firstWeekday: firstWeekday, movedBy: $0)
            }.filter { $0.days.contains(where: agenda.window.contains) }
        }

        var body: some View {
            let pages = weeks
            if size.isAccessibilitySize {
                VStack(spacing: 4) {
                    ForEach(pages.flatMap(\.days).filter(agenda.window.contains), id: \.self) { day in
                        if let tile = tile(day) {
                            NativeCalendarDayTile(
                                day: tile, today: agenda.window.start, isSelected: day == selection, stacked: true
                            ) { select(day) }
                        }
                    }
                }
                .padding(.horizontal, 20)
            } else {
                ScrollView(.horizontal) {
                    HStack(spacing: 0) {
                        ForEach(pages.indices, id: \.self) { index in
                            HStack(spacing: 0) {
                                ForEach(pages[index].days, id: \.self) { day in
                                    dayButton(day)
                                }
                            }
                            .padding(.horizontal, 16)
                            .containerRelativeFrame(.horizontal)
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollIndicators(.hidden)
                .scrollClipDisabled()
                .scrollTargetBehavior(.paging)
                .scrollPosition($position)
                .frame(height: 58)
                .onAppear {
                    if let index = pages.firstIndex(where: { $0.days.contains(selection) }) {
                        position.scrollTo(id: index, anchor: .leading)
                    }
                }
            }
        }

        private func tile(_ day: FinancialDate) -> NativePlannedDay? {
            agenda.groups.first(where: { $0.date == day }) ?? NativePlannedDay.ifValid(date: day, items: [])
        }

        @ViewBuilder private func dayButton(_ day: FinancialDate) -> some View {
            if let date = NativeFinancialDay.display(day), let tile = tile(day) {
                let selected = day == selection
                let red = Color(uiColor: .systemRed).mix(
                    with: .black, by: contrast == .increased ? 0.4 : 0.18, in: .device)
                Button {
                    select(day)
                } label: {
                    VStack(spacing: 0) {
                        Text(date, format: .dateTime.weekday(.abbreviated).locale(text.locale))
                            .textCase(.uppercase)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(selected ? Color.white : Lumen.secondaryInk)
                            .frame(maxWidth: .infinity, minHeight: 22)
                            .background(selected ? red : Color.clear)
                        Text(verbatim: String(day.day))
                            .font(.title3.weight(.bold))
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    .lineLimit(1).minimumScaleFactor(0.7)
                    .frame(maxWidth: 48)
                    .frame(height: 58)
                    .clipShape(.rect(cornerRadius: 12))
                    .modifier(LumenAgendaDay(selected: selected))
                    .scaleEffect(1 - compact * 0.17, anchor: .top)
                    .frame(minWidth: 44, maxWidth: .infinity, minHeight: 44)
                    .contentShape(.rect)
                }
                .buttonStyle(NativeUpcomingDayStyle())
                .disabled(!agenda.window.contains(day))
                .foregroundStyle(Color.primary.opacity(0.83))
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityLabel(
                    Text(
                        verbatim: agenda.window.contains(day)
                            ? text.tileLabel(tile, today: agenda.window.start) : text.date(day))
                )
                .accessibilityIdentifier("native.upcoming.day.\(NativeSubscriptionPlan.dayKey(day))")
            }
        }
    }

    private struct NativeUpcomingDayStyle: ButtonStyle {
        func makeBody(configuration: Configuration) -> some View {
            configuration.label.opacity(configuration.isPressed ? 0.6 : 1)
        }
    }

    struct NativeUpcomingLead: View {
        let item: NativePlannedItem
        let text: NativePlannedText

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                Text.shell(text.hidden ? "Upcoming" : item.isIncome ? "Next income" : "Next payment")
                    .font(.title2.weight(.semibold))
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) { chips }.fixedSize(horizontal: true, vertical: false)
                    VStack(alignment: .leading, spacing: 8) { chips }
                }
                .font(.headline)
            }
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.upcoming.lead")
        }

        @ViewBuilder private var chips: some View {
            chip(text.name(item), highlighted: true)
            chip(text.shortDate(item.date))
            if !text.hidden { chip(text.amount(item)) }
        }

        private func chip(_ value: String, highlighted: Bool = false) -> some View {
            Text(verbatim: value)
                .foregroundStyle(highlighted ? Color.black.opacity(0.85) : Color.white)
                .padding(.horizontal, 12)
                .frame(minHeight: 34)
                .background(
                    highlighted ? Color(uiColor: .systemYellow) : .white.opacity(0.11), in: .rect(cornerRadius: 9))
        }
    }

    struct NativeUpcomingRow: View {
        let item: NativePlannedItem
        let today: FinancialDate
        let text: NativePlannedText
        let open: () -> Void

        var body: some View {
            Button(action: open) {
                HStack(spacing: 8) {
                    Capsule()
                        .fill(NativeEntityStyle(text.hidden ? .uncategorized : item.identity).disc)
                        .frame(width: 3)
                        .accessibilityHidden(true)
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
                    .frame(maxWidth: .infinity, minHeight: 41, alignment: .leading)
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(minHeight: 68)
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
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: text.name(item)).font(.body.weight(.semibold))
                    .foregroundStyle(Color.primary.opacity(0.83))
                if let detail = text.detail(item, today: today) {
                    Text(verbatim: detail).font(.caption.weight(.medium)).foregroundStyle(Lumen.secondaryInk)
                }
            }
        }

        private func value(_ alignment: HorizontalAlignment) -> some View {
            VStack(alignment: alignment, spacing: 2) {
                if !text.hidden { Text(verbatim: text.amount(item)).monospacedDigit() }
                Text(verbatim: text.shortDate(item.date)).foregroundStyle(Lumen.secondaryInk)
            }
            .font(.footnote.weight(.semibold))
        }
    }
#endif
