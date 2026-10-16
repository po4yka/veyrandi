import VeyrandiCore

extension NativeOverviewSampleLedger {
    func transactionOperations() throws -> [LedgerCommandOperation] {
        let names = ["Housing", "Groceries", "Eating out", "Transport", "Travel", "Health", "Subscriptions"]
        let categories = try names.enumerated().map { index, name in
            try VeyrandiCore.Category(id: .init(id(10 + index)), metadata: metadata, name: name)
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
        var operations = categories.map(LedgerCommandOperation.category)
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
            let event = try LedgerEvent(
                id: .init(id(100 + index * 4)), metadata: metadata,
                dates: .init(financialDate: date(9, entry.0), recordedAt: dataset.referenceInstant),
                content: .init(components: [component], movements: [movement], classifications: splits))
            operations.append(.event(event))
        }
        return operations
    }
}
