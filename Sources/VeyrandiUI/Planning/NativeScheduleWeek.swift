#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeScheduleWeek: View {
        @Binding var selection: Date
        let earliest: FinancialDate?
        @Environment(\.locale) private var locale
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.dynamicTypeSize) private var size
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.amountsHidden) private var hidden
        @Namespace private var indicator

        var body: some View {
            if !hidden, !size.isAccessibilitySize, let selected = NativeFinancialDay.from(selection),
                let week = NativeCalendarWeek.ifAvailable(
                    containing: selected, firstWeekday: NativeCalendarWeekStart.firstWeekday(locale), movedBy: 0)
            {
                ViewThatFits(in: .horizontal) {
                    strip(week.days, selected: selected)
                    strip(week.days.filter { abs($0.days(to: selected)) <= 2 }, selected: selected)
                }
            }
        }

        private func strip(_ days: [FinancialDate], selected: FinancialDate) -> some View {
            let names = LumenWeekday.names(firstWeekday: 1, locale: locale, abbreviated: true)
            return HStack(spacing: 4) {
                ForEach(days, id: \.self) { day in
                    if let date = NativeFinancialDay.display(day) {
                        Button {
                            selection = date
                        } label: {
                            VStack(spacing: 4) {
                                Text(verbatim: names[NativeStoryMonth.weekday(of: day) - 1]).foregroundStyle(
                                    Lumen.secondaryInk)
                                Text(day.day, format: .number).monospacedDigit().fontWeight(
                                    day == selected ? .medium : .regular)
                            }
                            .font(Font.allo(.footnote))
                            .frame(minWidth: 44, maxWidth: .infinity, minHeight: 44)
                            .background {
                                if day == selected {
                                    let outline = LumenCalendarTileMetrics.shape
                                        .strokeBorder(.primary, lineWidth: contrast == .increased ? 2 : 1.5)
                                    if reduceMotion {
                                        outline
                                    } else {
                                        outline.matchedGeometryEffect(id: "date", in: indicator)
                                    }
                                }
                            }
                            .contentShape(.rect)
                        }
                        .buttonStyle(LumenCalendarPress())
                        .disabled(earliest.map { day < $0 } ?? false)
                        .accessibilityLabel(Text(date, format: .dateTime.weekday(.wide).year().month().day()))
                        .accessibilityAddTraits(day == selected ? .isSelected : [])
                    }
                }
            }
            .frame(maxWidth: LumenCalendarTileMetrics.maximumWidth)
            .animation(reduceMotion ? nil : Motion.settle(Motion.fast), value: selected)
        }
    }
#endif
