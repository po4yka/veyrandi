#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    struct NativePlannedLead: View {
        let data: NativePlannedCalendarData
        let text: NativePlannedText
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            VStack(alignment: .leading, spacing: 10) {
                if let total = text.total(data.wholeMonth, sum: .hours(data.hours.month, income: data.hours.income)) {
                    Text(verbatim: total).font(Font.allo(.body, weight: .medium)).monospacedDigit()
                        .accessibilityLabel(
                            Text(
                                verbatim: text.spokenTotal(
                                    data.wholeMonth, sum: .hours(data.hours.month, income: data.hours.income)) ?? total)
                        )
                        .accessibilityIdentifier("native.calendar.planned.total")
                }
                let figures =
                    textSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
                    : AnyLayout(HStackLayout(alignment: .top, spacing: 28))
                figures {
                    figure("Handled", data.handledDay, sum: .hours(data.hours.handled))
                    figure(
                        "Still to come", data.stillToComeDay,
                        sum: .hours(data.hours.stillToCome, income: data.hours.income))
                }
            }
            .accessibilityElement(children: .combine)
        }

        private func figure(
            _ title: LocalizedStringKey, _ day: NativePlannedDay, sum: NativePlannedSum
        ) -> some View {
            VStack(alignment: .leading, spacing: 1) {
                Text.shell(title).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                Text(verbatim: text.figure(day, sum: sum)).font(Font.allo(.subheadline, weight: .medium))
            }
        }
    }
#endif
