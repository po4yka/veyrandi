import VeyrandiCore

extension NativeOverviewSampleLedger {
    private static let sampleCategories: [(String, CategoryIcon, CategoryColor)] = [
        ("Housing", .house, .housing), ("Groceries", .shoppingBasket, .groceries), ("Eating out", .utensils, .eating),
        ("Transport", .bus, .transport), ("Travel", .plane, .travel), ("Health", .heartPulse, .health),
        ("Subscriptions", .calendarSync, .subscriptions),
    ]

    private typealias SampleEntry = (day: Int, amount: String, category: Int?)

    private static let julyEntries: [SampleEntry] = [
        (1, "2200", nil),
        (1, "702", 0), (10, "52.30", 0),
        (3, "61.20", 1), (9, "54.75", 1), (16, "68.10", 1), (23, "72.45", 1), (30, "57.90", 1),
        (4, "36", 2), (10, "48.50", 2), (17, "55.20", 2), (24, "43.10", 2), (31, "61.70", 2),
        (2, "25", 3), (8, "28.40", 3), (14, "30", 3), (22, "19.60", 3),
        (18, "64.46", 4), (19, "175", 4), (7, "285", 5), (21, "32.50", 5),
        (15, "39.37", 6), (24, "12.47", 6),
    ]
    private static let augustEntries: [SampleEntry] = [
        (1, "2200", nil),
        (1, "702", 0), (10, "46.20", 0),
        (4, "58.90", 1), (11, "62.40", 1), (18, "71.15", 1), (25, "55.30", 1), (31, "49.85", 1),
        (6, "41", 2), (8, "52.30", 2), (14, "38.60", 2), (22, "47.90", 2), (29, "29.40", 2),
        (3, "25", 3), (12, "22.50", 3), (24, "30", 3),
        (9, "412", 4), (15, "168.94", 4), (20, "24.50", 5),
        (15, "39.37", 6), (24, "12.47", 6),
    ]
    private static let septemberEntries: [SampleEntry] = [
        (1, "2200", nil), (19, "1210", nil),
        (1, "702", 0), (10, "50.50", 0),
        (4, "64.35", 1), (11, "50", 1), (17, "37.80", 1), (22, "60.15", 1), (24, "30.80", 1),
        (5, "32", 2), (8, "44", 2), (12, "37.37", 2), (17, "38.61", 2), (23, "16.42", 2),
        (2, "25", 3), (7, "17.50", 3), (14, "30", 3), (20, "23.72", 3),
        (16, "39.70", 4), (18, "8.33", 4), (22, "18.13", 5),
        (15, "39.37", 6), (24, "12.47", 6),
    ]

    func transactionOperations() throws -> [LedgerCommandOperation] {
        let categories = try Self.sampleCategories.enumerated().map { index, category in
            try VeyrandiCore.Category(
                id: .init(id(10 + index)), metadata: metadata, name: dataset.name(category.0), icon: category.1,
                color: category.2)
        }
        let market = try Place(
            id: .init(id(95)), metadata: metadata, name: dataset.name("Central Market"),
            location: GeoLocation(latitude: 41.7105, longitude: 44.7935), address: dataset.name("Station Square 1"))
        let cafe = try Place(
            id: .init(id(96)), metadata: metadata, name: dataset.name("Corner Cafe"),
            location: GeoLocation(latitude: 41.6938, longitude: 44.8015), address: dataset.name("Old Town 7"))
        let kiosk = try Place(id: .init(id(97)), metadata: metadata, name: dataset.name("Ticket Kiosk"))
        let places = [1: market, 2: cafe, 3: kiosk]
        var operations = categories.map(LedgerCommandOperation.category) + [market, cafe, kiosk].map { .place($0) }
        let months = [
            (7, 600, Self.julyEntries), (8, 500, Self.augustEntries), (9, 100, Self.septemberEntries),
        ]
        for (month, firstID, entries) in months {
            for (index, entry) in entries.enumerated() {
                let place = entry.day < 24 ? entry.category.flatMap { places[$0] } : nil
                operations.append(
                    .event(
                        try sampleEvent(
                            entry, date: date(month, entry.day), firstID: firstID + index * 4,
                            category: entry.category.map { categories[$0] }, place: place)))
            }
        }
        return operations
    }

    private func sampleEvent(
        _ entry: SampleEntry, date: FinancialDate, firstID: Int, category: VeyrandiCore.Category?, place: Place?
    ) throws -> LedgerEvent {
        let amount = try Money(entry.amount, currency: .eur)
        let component = try EventComponent(
            id: .init(id(firstID + 1)), metadata: metadata, purpose: category == nil ? .income : .expense,
            amount: amount)
        let reference = ScopedReference<EventComponent>(spaceID: dataset.scope.spaceID, id: component.id)
        let movement = try AccountMovement(
            id: .init(id(firstID + 2)), metadata: metadata, component: reference,
            unit: everydayUnit, amount: category == nil ? amount : amount.negated())
        let splits = try category.map {
            try ClassificationSplit(
                id: .init(id(firstID + 3)), metadata: metadata, component: reference,
                amount: amount, category: .init(spaceID: dataset.scope.spaceID, id: $0.id))
        }
        return try LedgerEvent(
            id: .init(id(firstID)), metadata: metadata,
            dates: .init(financialDate: date, recordedAt: recordedAt(date)),
            content: .init(
                components: [component], movements: [movement], classifications: splits.map { [$0] } ?? [],
                annotations: .init(place: place.map { .init(spaceID: dataset.scope.spaceID, id: $0.id) })))
    }
}
