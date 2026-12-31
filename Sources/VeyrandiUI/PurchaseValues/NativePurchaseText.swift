#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePurchaseText {
        let locale: Locale
        let hidden: Bool
        var figures: FigureRenderer?
        var today: FinancialDate?

        func money(_ value: Money?) -> String {
            guard let value else { return "" }
            guard !hidden else {
                return String(HeroFigure.parts(for: .hidden(value.currency), locale: locale).characters)
            }
            return Localizer(locale: locale).money(value)
        }

        func spokenMoney(_ value: Money) -> String {
            let localizer = Localizer(locale: locale)
            return hidden ? localizer("Amounts are hidden") : localizer.spokenMoney(value)
        }

        func money(_ value: Money, estimated: Bool) -> String {
            (estimated && !hidden ? "≈\u{00A0}" : "") + money(value)
        }

        func spokenMoney(_ value: Money, estimated: Bool, phrase: Bool) -> String {
            hidden
                ? spokenMoney(value)
                : Localizer(locale: locale).spokenMoney(value, estimated: estimated, phrase: phrase)
        }

        func envelope(_ value: NativeEnvelopeAfter, confirmed: Bool = false) -> (shown: String, spoken: String) {
            let localizer = Localizer(locale: locale)
            let amount = value.isOver ? value.after.negated() : value.after
            let shown = money(amount, estimated: value.isEstimated)
            let spoken = { (phrase: Bool) in spokenMoney(amount, estimated: value.isEstimated, phrase: phrase) }
            let name = value.envelope.name
            return switch (value.isOver, confirmed) {
            case (true, false): (localizer("Over by \(shown)"), localizer("Over by \(spoken(true))"))
            case (true, true):
                (
                    localizer("Over \(name) by \(shown) if confirmed"),
                    localizer("Over \(name) by \(spoken(true)) if confirmed")
                )
            case (false, false): (localizer("\(shown) left in \(name)"), localizer("\(spoken(false)) left in \(name)"))
            case (false, true):
                (
                    localizer("\(shown) left in \(name) if confirmed"),
                    localizer("\(spoken(false)) left in \(name) if confirmed")
                )
            }
        }

        func amount(_ value: Money, on day: FinancialDate? = nil, as meaning: NativeFigure.Meaning = .cost) -> (
            shown: String, spoken: String
        ) {
            if !hidden, let time = figures?.text(value, on: day ?? today, as: meaning, estimated: false) { return time }
            let text = money(value)
            return (text, hidden ? spokenMoney(value) : text)
        }

        func price(_ value: Money) -> Text {
            let price = amount(value)
            return Text(verbatim: price.shown).monospacedDigit().accessibilityLabel(Text(verbatim: price.spoken))
        }

        func shown(_ value: Money, as meaning: NativeFigure.Meaning = .cost) -> String {
            amount(value, as: meaning).shown
        }

        func total(_ prices: [Money]) -> (shown: String, spoken: String)? {
            guard !hidden, let today, let figures else { return nil }
            let money = FigureEntry.sign(of: prices.map { ExactRational($0.amount) })
            return figures.block({ basis in
                FigureBlock(entries: [
                    FigureEntry(
                        hours: basis.total(prices.map { ($0, today) }), money: money, as: .cost, estimated: false
                    )
                ])
            })?.first?.text
        }

        func signed(_ value: Money) -> String {
            hidden ? money(value) : Localizer(locale: locale).money(value, signed: true)
        }

        func day(_ value: FinancialDate) -> String {
            NativeFinancialDay.display(value)?.formatted(.dateTime.shown(in: locale).day().month().year()) ?? ""
        }

        func dayAndMonth(_ value: FinancialDate) -> String {
            NativeFinancialDay.display(value)?.formatted(.dateTime.shown(in: locale).day().month()) ?? ""
        }

        func spokenDayAndMonth(_ value: FinancialDate) -> String {
            NativeFinancialDay.display(value)?.formatted(.dateTime.shown(in: locale).day().month(.wide)) ?? ""
        }

        func sources(_ rate: NativeMissingRate) -> String {
            rate.sources.map(\.code).formatted(.list(type: .or).locale(locale))
        }

        func instant(_ value: Date) -> String {
            value.formatted(.dateTime.shown(in: locale).day().month().hour().minute())
        }
    }

    @propertyWrapper
    struct PurchaseText: DynamicProperty {
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Figures private var figures

        @MainActor var wrappedValue: NativePurchaseText {
            .init(
                locale: locale, hidden: hidden, figures: figures,
                today: ledger.financialDay(referenceDate))
        }
    }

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

        static func tags(_ book: LedgerBook?) -> [Tag] {
            (book?.catalog.tags ?? []).filter { $0.metadata.state.isActive }.sorted { $0.name < $1.name }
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

        static func hiddenTitle(of event: EntityID<LedgerEvent>, in book: LedgerBook?, locale: Locale) -> String {
            guard let book, let event = book.events.first(where: { $0.id == event }),
                let payee = NativeSourceRecords.payee(of: event, in: book)
            else { return Localizer(locale: locale)("Purchase record") }
            return NativeNameMask.masked(payee)
        }
    }
#endif
