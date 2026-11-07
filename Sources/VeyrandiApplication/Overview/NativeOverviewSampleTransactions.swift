import VeyrandiCore

extension NativeOverviewSampleLedger {
    private static let sampleCategories: [(String, CategoryIcon, CategoryColor)] = [
        ("Housing", .house, .housing), ("Groceries", .shoppingBasket, .groceries), ("Eating out", .utensils, .eating),
        ("Transport", .bus, .transport), ("Travel", .plane, .travel), ("Health", .heartPulse, .health),
        ("Subscriptions", .calendarSync, .subscriptions),
    ]

    func transactionOperations() throws -> [LedgerCommandOperation] {
        let categories = try Self.sampleCategories.enumerated().map { index, category in
            try VeyrandiCore.Category(
                id: .init(id(10 + index)), metadata: metadata, name: category.0, icon: category.1,
                color: category.2)
        }
        let entries: [(Int, String, Int?)] = [
            (1, "2200", nil), (19, "1210", nil),
            (1, "702", 0), (10, "50.50", 0),
            (4, "64.35", 1), (11, "50", 1), (17, "37.80", 1), (22, "60.15", 1), (24, "30.80", 1),
            (5, "32", 2), (8, "44", 2), (12, "37.37", 2), (17, "38.61", 2), (23, "16.42", 2),
            (2, "25", 3), (7, "17.50", 3), (14, "30", 3), (20, "23.72", 3),
            (16, "39.70", 4), (18, "8.33", 4), (22, "18.13", 5),
            (15, "39.37", 6), (24, "12.47", 6),
        ]
        // Synthetic places: two with a map position, one without. The category of a record selects its place.
        let market = try Place(
            id: .init(id(95)), metadata: metadata, name: "Central Market",
            location: GeoLocation(latitude: 41.7105, longitude: 44.7935), address: "Station Square 1")
        let cafe = try Place(
            id: .init(id(96)), metadata: metadata, name: "Corner Cafe",
            location: GeoLocation(latitude: 41.6938, longitude: 44.8015), address: "Old Town 7")
        let kiosk = try Place(id: .init(id(97)), metadata: metadata, name: "Ticket Kiosk")
        let places = [1: market, 2: cafe, 3: kiosk]
        var operations = categories.map(LedgerCommandOperation.category) + [market, cafe, kiosk].map { .place($0) }
        for (index, entry) in entries.enumerated() {
            let amount = try Money(entry.1, currency: .eur)
            let component = try EventComponent(
                id: .init(id(101 + index * 4)), metadata: metadata,
                purpose: entry.2 == nil ? .income : .expense, amount: amount)
            let reference = ScopedReference<EventComponent>(spaceID: dataset.scope.spaceID, id: component.id)
            let movement = try AccountMovement(
                id: .init(id(102 + index * 4)), metadata: metadata, component: reference,
                unit: everydayUnit, amount: entry.2 == nil ? amount : amount.negated())
            var splits: [ClassificationSplit] = []
            if let category = entry.2 {
                splits.append(
                    try .init(
                        id: .init(id(103 + index * 4)), metadata: metadata, component: reference,
                        amount: amount, category: .init(spaceID: dataset.scope.spaceID, id: categories[category].id)))
            }
            // The latest records stay without a place, so a person sees how to add one.
            let place = entry.0 < 24 ? entry.2.flatMap { places[$0] } : nil
            let event = try LedgerEvent(
                id: .init(id(100 + index * 4)), metadata: metadata,
                dates: .init(financialDate: date(9, entry.0), recordedAt: dataset.referenceInstant),
                content: .init(
                    components: [component], movements: [movement], classifications: splits,
                    annotations: .init(place: place.map { .init(spaceID: dataset.scope.spaceID, id: $0.id) })))
            operations.append(.event(event))
        }
        return operations
    }
}
