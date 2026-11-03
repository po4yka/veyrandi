#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Money, dates, and names of the purchase decision views. Hidden mode shows no amount.
    struct NativePurchaseText {
        let locale: Locale
        let hidden: Bool

        func money(_ value: Money?) -> String {
            guard let value, !hidden else { return "" }
            return Localizer(locale: locale).money(value)
        }

        func signed(_ value: Money) -> String {
            hidden ? "" : Localizer(locale: locale).money(value, signed: true)
        }

        func day(_ value: FinancialDate) -> String {
            NativeFinancialDay.display(value)?.formatted(.dateTime.day().month().year()) ?? ""
        }

        func instant(_ value: Date) -> String {
            value.formatted(.dateTime.day().month().hour().minute())
        }
    }

    /// The categories and payees that the forms offer: the active ones, by name.
    @MainActor
    enum NativePurchaseCatalog {
        static func categories(_ book: LedgerBook?, expense: Bool = true) -> [VeyrandiCore.Category] {
            (book?.catalog.categories ?? []).filter {
                $0.metadata.state.isActive && (!expense || $0.applicability != .income)
            }.sorted { $0.name < $1.name }
        }

        static func payees(_ book: LedgerBook?) -> [Counterparty] {
            (book?.catalog.counterparties ?? []).filter { $0.metadata.state.isActive }.sorted { $0.name < $1.name }
        }

        static func categoryName(_ id: EntityID<VeyrandiCore.Category>?, in book: LedgerBook?) -> String? {
            guard let id else { return nil }
            return book?.catalog.categories.first { $0.id == id }?.name
        }

        static func title(of event: EntityID<LedgerEvent>, in book: LedgerBook?) -> String {
            guard let event = book?.events.first(where: { $0.id == event }) else { return "" }
            let payee = event.components.first?.counterparty.flatMap { ref in
                book?.catalog.counterparties.first { $0.id == ref.id }?.name
            }
            return payee ?? event.content.annotations.note ?? ""
        }
    }
#endif
