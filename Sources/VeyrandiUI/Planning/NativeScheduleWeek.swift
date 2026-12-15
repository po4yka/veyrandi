#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeScheduleWeek: View {
        @Binding var selection: Date
        let earliest: FinancialDate?
        @Environment(\.locale) private var locale
        @Environment(\.nativePalette) private var palette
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
            HStack(spacing: 0) {
                ForEach(days, id: \.self) { day in
                    if let date = NativeFinancialDay.display(day) {
                        Button {
                            selection = date
                        } label: {
                            VStack(spacing: 4) {
                                Text(date, format: .dateTime.weekday(.narrow)).foregroundStyle(Lumen.secondaryInk)
                                Text(day.day, format: .number).fontWeight(day == selected ? .semibold : .regular)
                            }
                            .font(.footnote)
                            .frame(minWidth: 44, maxWidth: .infinity, minHeight: 44)
                            .background {
                                if day == selected {
                                    Capsule().strokeBorder(Lumen.tint(palette), lineWidth: 2)
                                        .matchedGeometryEffect(id: "date", in: indicator)
                                }
                            }
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .disabled(earliest.map { day < $0 } ?? false)
                        .accessibilityLabel(Text(date, format: .dateTime.weekday(.wide).year().month().day()))
                        .accessibilityAddTraits(day == selected ? .isSelected : [])
                    }
                }
            }
            .animation(reduceMotion ? nil : Motion.settle(Motion.fast), value: selected)
        }
    }
#endif
