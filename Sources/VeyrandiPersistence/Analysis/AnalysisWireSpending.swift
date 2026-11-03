import Foundation
import VeyrandiApplication
import VeyrandiCore

/// The spending facts of an Ask AI result. The compared periods come again from the reviewed request.
struct AnalysisWireSpending: Codable {
    struct Category: Codable {
        let id: String
        let category: UUID?
        let name: String
        let current: LedgerWireMoney
        let previous: LedgerWireMoney
        let events: [UUID]
    }

    let currency: String
    let complete: Bool
    let categories: [Category]

    init(_ value: NativeSpendingFacts) {
        currency = value.currency.code; complete = value.complete
        categories = value.categories.map {
            .init(
                id: $0.id, category: $0.category?.id.rawValue, name: $0.name, current: .init($0.current),
                previous: .init($0.previous), events: $0.events.map(\.id.rawValue))
        }
    }

    func value(request: NativeAccountAnalysisRequest, spaceID: SpaceID) throws -> NativeSpendingFacts {
        try .init(
            window: NativeSpendingWindow((request.spending ?? .init()).period, cutoff: request.cutoff),
            currency: Currency(code: currency),
            categories: categories.map {
                try .init(
                    id: $0.id, category: $0.category.map { .init(spaceID: spaceID, id: .init($0)) }, name: $0.name,
                    current: $0.current.value(), previous: $0.previous.value(),
                    events: $0.events.map { .init(spaceID: spaceID, id: .init($0)) })
            }, complete: complete)
    }
}
