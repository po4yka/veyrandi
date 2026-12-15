import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacWorkDraft {
    enum Choice: Hashable {
        case price, plan(UUID), record(EntityID<LedgerEvent>)
    }

    var choice = Choice.price
    var name = ""
    var price = ""
    var costCurrency: Currency?
    var start = Date()
    var end = Date()
    var useJobs = false
    var jobs: Set<EntityID<Job>> = []
    var pay = NativeWorkPayBasis.net
    var source = NativeWorkHoursSource.terms
    var net = ""
    var hours = ""
    var payCurrency: Currency?

    mutating func load(_ original: NativeOverviewWorkInsight?, currency: Currency, locale: Locale) {
        costCurrency = currency
        payCurrency = currency
        guard let original else { return }
        func number(_ value: ExactDecimal) -> String {
            value.canonicalString.replacingOccurrences(of: ".", with: locale.decimalSeparator ?? ".")
        }
        start = Self.date(original.period.start) ?? start
        end = Self.date(original.period.end) ?? end
        switch original.cost {
        case .price(let title, let amount):
            name = title
            price = number(amount.amount)
            costCurrency = amount.currency
        case .plan(let id): choice = .plan(id)
        case .record(let id): choice = .record(id)
        case nil: break
        }
        switch original.earnings {
        case .entered(let pay, let paidHours):
            net = number(pay.amount)
            payCurrency = pay.currency
            hours = number(paidHours)
        case .jobs(let selected, let basis, let terms):
            useJobs = true
            jobs = Set(selected)
            pay = basis
            source = terms
        }
    }

    func transactions(life: MacLife, book: LedgerBook) -> [LedgerEvent] {
        var ids: [EntityID<LedgerEvent>] = []
        if case .record(let id) = choice { ids.append(id) }
        for plan in life.book.plans {
            if case .bought(let event)? = plan.wishlist { ids.append(event) }
        }
        return NativeWorkComparison.records(ids, in: book)
    }

    func value(locale: Locale) -> NativeOverviewWorkInsight? {
        guard let first = MacFinancialDateText.localDay(start), let last = MacFinancialDateText.localDay(end)
        else { return nil }
        do {
            let cost: NativeWorkCost
            switch choice {
            case .price:
                guard let costCurrency else { return nil }
                let amount = try LocalizedMoneyInput.parse(price, currency: costCurrency, locale: locale)
                cost = .price(name: name, amount: amount)
            case .plan(let id): cost = .plan(id)
            case .record(let id): cost = .record(id)
            }
            let earnings: NativeWorkEarnings
            if useJobs {
                guard !jobs.isEmpty else { return nil }
                let ordered = jobs.sorted { $0.rawValue.uuidString < $1.rawValue.uuidString }
                earnings = .jobs(ordered, pay: pay, hours: source)
            } else {
                guard let payCurrency else { return nil }
                earnings = .entered(
                    netPay: try LocalizedMoneyInput.parse(net, currency: payCurrency, locale: locale),
                    paidHours: try NativeLocalizedDecimalInput.parse(
                        hours, maximumFractionDigits: 6, localeIdentifier: locale.identifier))
            }
            return try .init(cost: cost, earnings: earnings, period: .init(start: first, end: last))
        } catch { return nil }
    }

    static func date(_ day: FinancialDate) -> Date? {
        DateComponents(
            calendar: Calendar(identifier: .gregorian), timeZone: .current,
            year: day.year, month: day.month, day: day.day, hour: 12
        ).date
    }
}
