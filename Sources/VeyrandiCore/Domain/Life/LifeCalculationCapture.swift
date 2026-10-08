enum WorkPayCapture {
    static func context(_ read: WorkPayRead) throws -> FinancialCalculationContext {
        let space = read.context.basis.spaceID
        guard read.job.metadata.state.hasFinancialEffect else {
            throw DomainValidationError.invalidState("inactive job")
        }
        let records =
            try [FinancialInputCapture.record(.init(spaceID: space, id: read.job.id), metadata: read.job.metadata)]
            + read.terms.map {
                try FinancialInputCapture.record(.init(spaceID: space, id: $0.id), metadata: $0.metadata)
            }
            + read.entries.map {
                try FinancialInputCapture.record(.init(spaceID: space, id: $0.shift.id), metadata: $0.shift.metadata)
            }
        return try read.context.capturing(records)
    }
}
enum ShoppingCapture {
    static func context(_ read: ShoppingCalculationRead) throws -> FinancialCalculationContext {
        let space = read.context.basis.spaceID
        guard read.list.metadata.state.hasFinancialEffect else {
            throw DomainValidationError.invalidState("inactive shopping list")
        }
        let records =
            try [FinancialInputCapture.record(.init(spaceID: space, id: read.list.id), metadata: read.list.metadata)]
            + read.items.map {
                try FinancialInputCapture.record(.init(spaceID: space, id: $0.id), metadata: $0.metadata)
            }
        return try read.context.capturing(records)
    }
}
