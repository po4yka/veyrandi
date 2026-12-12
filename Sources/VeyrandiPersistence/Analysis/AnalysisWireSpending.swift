import Foundation
import VeyrandiApplication
import VeyrandiCore

struct AnalysisWireSpending: Codable {
    struct Category: Codable {
        let id: String
        let category: UUID?
        let name: String
        let current: LedgerWireMoney
        let previous: LedgerWireMoney
        let change: LedgerWireMoney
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
    }

    let totals: Totals?
    let converted: Bool
    let forecast: Forecast?
    let currency: String
    let complete: Bool
    let categories: [Category]

    init(_ value: NativeSpendingFacts) {
        converted = value.converted
        totals = value.totals.map {
            .init(current: .init($0.current), previous: .init($0.previous), change: .init($0.change))
        }
        forecast = value.forecast.map {
            .init(
                total: .init($0.total), months: $0.months.map(LedgerWireMoney.init),
                subscriptions: $0.subscriptions, excluded: $0.excluded)
        }
        currency = value.currency.code; complete = value.complete
        categories = value.categories.map {
            .init(
                id: $0.id, category: $0.category?.id.rawValue, name: $0.name, current: .init($0.current),
                previous: .init($0.previous), change: .init($0.change), events: $0.events.map(\.id.rawValue))
        }
    }

    func value(request: NativeAccountAnalysisRequest, spaceID: SpaceID) throws -> NativeSpendingFacts {
        try .init(
            window: NativeSpendingWindow(request.spending.period, cutoff: request.cutoff),
            currency: Currency(code: currency),
            categories: categories.map {
                try .init(
                    id: $0.id, category: $0.category.map { .init(spaceID: spaceID, id: .init($0)) }, name: $0.name,
                    current: $0.current.value(), previous: $0.previous.value(), change: $0.change.value(),
                    events: $0.events.map { .init(spaceID: spaceID, id: .init($0)) })
            }, complete: complete,
            totals: totals.map {
                try .init(current: $0.current.value(), previous: $0.previous.value(), change: $0.change.value())
            }, converted: converted,
            forecast: forecast.map {
                try .init(
                    total: $0.total.value(), months: $0.months.map { try $0.value() },
                    subscriptions: $0.subscriptions, excluded: $0.excluded)
            })
    }
}
