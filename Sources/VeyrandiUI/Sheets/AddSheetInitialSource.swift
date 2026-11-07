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
            case .draft(let id):
                _ = await entry?.resumeSavedDraft(id: id)
            case .template(let template):
                if let today { await entry?.startTemplate(template, date: today, locale: locale) }
            case .duplicate(let event):
                if let today { await entry?.duplicate(event, date: today, locale: locale) }
            case .planPayment(let seed):
                if let today { await entry?.startPlanPayment(seed, date: today, locale: locale) }
            case .purchase(let seed):
                if let today { await entry?.startFilled(seed, date: today, locale: locale) }
            }
        }
    }
#endif
