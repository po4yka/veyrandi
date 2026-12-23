#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiCore

    struct NativePlanningPeriodDate: View {
        let title: LocalizedStringKey
        let day: FinancialDate
        let locale: Locale
        var body: some View {
            LabeledContent {
                if let date = NativeFinancialDay.display(day) {
                    Text(verbatim: date.formatted(.dateTime.shown(in: locale).year().month().day()))
                } else {
                    Text.shell("Unavailable")
                }
            } label: {
                Text.shell(title)
            }
        }
    }
#endif
