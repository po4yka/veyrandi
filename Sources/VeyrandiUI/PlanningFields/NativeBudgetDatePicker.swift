#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiCore

    struct NativeBudgetDatePicker: View {
        let title: LocalizedStringKey
        let selection: Binding<Date>
        let day: FinancialDate
        @Environment(\.locale) private var displayLocale

        var body: some View {
            DatePicker(selection: selection, displayedComponents: .date) { Text.shell(title) }
                .accessibilityLabel(Text.shell(title))
                .accessibilityValue(selectedDate)
        }

        private var selectedDate: Text {
            guard let date = NativeFinancialDay.display(day) else { return Text.shell("Unavailable") }
            return Text(verbatim: date.formatted(.dateTime.shown(in: displayLocale).year().month().day()))
        }
    }
#endif
