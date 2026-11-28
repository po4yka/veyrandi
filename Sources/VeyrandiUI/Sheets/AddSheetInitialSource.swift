#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    extension AddSheet.InitialSource {
        @MainActor func begin(
            in entry: NativeEntrySession?, today: FinancialDate?, locale: Locale
        ) async {
            switch self {
            case .edit(let event):
                await entry?.beginEdit(event, locale: locale)
            case .draft(let id):
                _ = await entry?.resumeSavedDraft(id: id)
            case .template, .duplicate, .planPayment, .purchase, .account:
                guard let today else { return }
                await beginDated(in: entry, today: today, locale: locale)
            }
        }

        @MainActor private func beginDated(
            in entry: NativeEntrySession?, today: FinancialDate, locale: Locale
        ) async {
            switch self {
            case .edit, .draft:
                break
            case .template(let template):
                await entry?.startTemplate(template, date: today, locale: locale)
            case .duplicate(let event):
                await entry?.duplicate(event, date: today, locale: locale)
            case .planPayment(let seed):
                await entry?.startPlanPayment(seed, date: today, locale: locale)
            case .purchase(let seed):
                await entry?.startFilled(seed, date: today, locale: locale)
            case .account(let unit, let cover):
                guard let entry else { return }
                await Self.beginAccount(unit, cover: cover, in: entry, today: today, locale: locale)
            }
        }

        @MainActor private static func beginAccount(
            _ unit: ScopedReference<AccountUnit>, cover: Money?, in entry: NativeEntrySession, today: FinancialDate,
            locale: Locale
        ) async {
            await entry.start(date: today, kind: cover == nil ? .expense : .transfer, locale: locale)
            let book = entry.ledger.book
            entry.updateInput { input in
                guard let cover else {
                    input.source = unit
                    return
                }
                input.destination = unit
                if input.source == unit {
                    input.source = book?.units.first { other in
                        other.id != unit.id && other.currency == cover.currency && other.metadata.state.isActive
                    }.map { .init(spaceID: unit.spaceID, id: $0.id) }
                }
                input.amountText = LocalizedMoneyInput.text(cover, locale: locale)
            }
        }
    }
#endif
