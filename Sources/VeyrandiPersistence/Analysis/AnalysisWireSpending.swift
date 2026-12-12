import Foundation
import VeyrandiApplication
import VeyrandiCore

struct AnalysisWireSpending: Codable {
    struct Category: Codable {
        let id: String
        let category: UUID?
        let name: String
        let amounts: Totals
        let events: [UUID]
    }

    struct Forecast: Codable {
        let total: LedgerWireMoney
        let months: [LedgerWireMoney]
        let subscriptions: Int
        let excluded: Int
    }

    struct Totals: Codable {
        let current: LedgerWireMoney
        let previous: LedgerWireMoney
        let change: LedgerWireMoney
        let currentEstimated: Bool
        let previousEstimated: Bool

        init(_ value: NativeSpendingTotals) {
            current = .init(value.current)
            previous = .init(value.previous)
            change = .init(value.change)
            currentEstimated = value.estimates.current
            previousEstimated = value.estimates.previous
        }

        func value() throws -> NativeSpendingTotals {
            try .init(
                current: current.value(), previous: previous.value(), change: change.value(),
                estimates: .init(previous: previousEstimated, current: currentEstimated))
        }
    }

    let totals: Totals?
    let converted: Bool
    let forecast: Forecast?
    let currency: String
    let complete: Bool
    let categories: [Category]

    init(_ value: NativeSpendingFacts) {
        converted = value.converted
        totals = value.totals.map(Totals.init)
        forecast = value.forecast.map {
            .init(
                total: .init($0.total), months: $0.months.map(LedgerWireMoney.init),
                subscriptions: $0.subscriptions, excluded: $0.excluded)
        }
        currency = value.currency.code; complete = value.complete
        categories = value.categories.map {
            .init(
                id: $0.id, category: $0.category?.id.rawValue, name: $0.name,
                amounts: .init($0.amounts), events: $0.events.map(\.id.rawValue))
        }
    }

    func value(request: NativeAccountAnalysisRequest, spaceID: SpaceID) throws -> NativeSpendingFacts {
        try .init(
            window: NativeSpendingWindow(request.spending.period, cutoff: request.cutoff),
            currency: Currency(code: currency),
            categories: categories.map {
                try .init(
                    id: $0.id, category: $0.category.map { .init(spaceID: spaceID, id: .init($0)) }, name: $0.name,
                    amounts: $0.amounts.value(),
                    events: $0.events.map { .init(spaceID: spaceID, id: .init($0)) })
            }, complete: complete,
            totals: totals?.value(), converted: converted,
            forecast: forecast.map {
                try .init(
                    total: $0.total.value(), months: $0.months.map { try $0.value() },
                    subscriptions: $0.subscriptions, excluded: $0.excluded)
            })
    }
}
