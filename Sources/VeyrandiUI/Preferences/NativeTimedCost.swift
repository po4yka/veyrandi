#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeTimedCost: Identifiable {
        private static let shown = 5
        private static let searched = 60

        let id: EntityID<LedgerEvent>
        let title: String
        let date: FinancialDate
        let money: Money
        let hours: ExactRational
        let time: FigureTime

        func detail(_ locale: Locale) -> String {
            let day = NativeFinancialDay.display(date)?.formatted(.dateTime.month().day().shown(in: locale))
            return [day, Localizer(locale: locale).money(money)].compactMap(\.self).joined(separator: " · ")
        }

        @MainActor static func latest(
            in ledger: NativeLedgerSession?, asOf day: FinancialDate, figures: FigureRenderer
        ) -> [NativeTimedCost] {
            guard let ledger, let book = ledger.book else { return [] }
            var costs: [NativeTimedCost] = []
            for event in book.recentEvents(asOf: day).prefix(searched) where costs.count < shown {
                do {
                    guard let record = try figures.lifeRecord(of: event, refunds: ledger.lifeTimeRefunds),
                        case .success(let value)? = record.cost,
                        let money = try total(record.lines.filter(\.expense)),
                        let time = figures.lifeTimes([
                            FigureEntry(
                                hours: value.hours, money: ExactRational(money.amount), as: .cost, estimated: false)
                        ])?.first, value.hours.isPositive
                    else { continue }
                    let names = NativeTransactionRowNames(
                        event: event, book: book, hidden: false, localizer: figures.localizer)
                    costs.append(
                        .init(
                            id: event.id, title: names.title ?? figures.localizer("Record"),
                            date: event.dates.financialDate, money: money, hours: value.hours, time: time))
                } catch {
                    NativeFailureLog.record("latest cost time", error)
                }
            }
            return costs
        }

        private static func total(_ lines: [NativeLifeTimeRecord.Line]) throws -> Money? {
            guard let first = lines.first, lines.allSatisfy({ $0.amount.currency == first.amount.currency })
            else { return nil }
            return try lines.dropFirst().reduce(first.amount) { try $0.adding($1.amount) }.negated()
        }
    }

    struct NativeTimedCostRow: View {
        let cost: NativeTimedCost
        let selected: Bool
        let select: () -> Void
        @Environment(\.locale) private var locale

        var body: some View {
            let detail = cost.detail(locale)
            Button(action: select) {
                LabeledContent {
                    Text(verbatim: cost.time.shown).monospacedDigit()
                        .foregroundStyle(selected ? Color.primary : Lumen.secondaryInk)
                } label: {
                    Text(verbatim: cost.title)
                    Text(verbatim: detail)
                }
                .fontWeight(selected ? .medium : .regular)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(
                Text(verbatim: [cost.title, detail, cost.time.spoken].joined(separator: ", "))
            )
            .accessibilityAddTraits(selected ? [.isSelected] : [])
            .accessibilityIdentifier("native.timeRate.cost")
        }
    }
#endif
