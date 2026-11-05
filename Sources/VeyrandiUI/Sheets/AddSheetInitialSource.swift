#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    extension AddSheet.InitialSource {
        /// Opens the entry form on this source. A source that needs a date does nothing without one.
        @MainActor func begin(in entry: NativeEntrySession?, today: FinancialDate?, locale: Locale) async {
            switch self {
            case .edit(let event):
                await entry?.beginEdit(event, locale: locale)
            case .template(let template):
                if let today { await entry?.startTemplate(template, date: today, locale: locale) }
            case .duplicate(let event):
                if let today { await entry?.duplicate(event, date: today, locale: locale) }
            }
        }
    }
#endif
