public import VeyrandiCore

extension FinancialDate {
    public static func ifValid(year: Int, month: Int, day: Int) -> FinancialDate? {
        do { return try FinancialDate(year: year, month: month, day: day) } catch { return nil }
    }

    public func addingDaysIfInRange(_ days: Int) -> FinancialDate? {
        do { return try adding(days: days) } catch { return nil }
    }
}

extension Money {
    public var negatedIfRepresentable: Money? {
        do { return try negated() } catch { return nil }
    }
}
