import Testing
import VeyrandiCore

@Suite("Typed exact quantities")
struct NumericUnitTests {
    @Test("Same-unit arithmetic and ratios retain and cancel their declared units")
    func sameUnitsAndRatios() throws {
        let paid = try ExactQuantity(value: ExactRational(ExactDecimal("12")), unit: .money(.eur))
        let extra = try ExactQuantity(value: ExactRational(ExactDecimal("8")), unit: .money(.eur))
        let total = try paid.adding(extra)
        #expect(total == (try ExactQuantity(value: ExactRational(ExactDecimal("20")), unit: .money(.eur))))
        #expect(try total.subtracting(extra) == paid)
        let hours = try ExactQuantity(value: ExactRational(ExactDecimal("4")), unit: .duration(.hour))
        let rate = try hours.ratio(to: total)
        #expect(rate.numeratorUnit == .duration(.hour))
        #expect(rate.denominatorUnit == .money(.eur))
        #expect(try rate.applying(to: total) == hours)
        #expect(throws: DomainValidationError.currencyMismatch) {
            try rate.applying(to: ExactQuantity(value: total.value, unit: .money(.usd)))
        }
        #expect(throws: DomainValidationError.invalidValue("division by zero")) {
            try hours.ratio(to: ExactQuantity(value: .zero, unit: .money(.eur)))
        }
        #expect(try hours.scaled(by: ExactRational(ExactDecimal("2"))).value == ExactRational(ExactDecimal("8")))
    }

    @Test("Counts and asset references preserve their distinct identities")
    func namedAndScopedUnits() throws {
        #expect(throws: DomainValidationError.invalidValue("count unit")) { try CountUnit(identifier: " \n") }
        let item = try NumericUnit.count(CountUnit(identifier: "item"))
        let serving = try NumericUnit.count(CountUnit(identifier: "serving"))
        #expect(throws: DomainValidationError.invalidValue("numeric unit mismatch")) {
            try ExactQuantity(value: .one, unit: item).adding(ExactQuantity(value: .one, unit: serving))
        }
        let assetID = EntityID<AssetUnit>()
        let first = NumericUnit.asset(ScopedReference<AssetUnit>(spaceID: SpaceID(), id: assetID))
        let other = NumericUnit.asset(ScopedReference<AssetUnit>(spaceID: SpaceID(), id: assetID))
        #expect(throws: DomainValidationError.invalidValue("numeric unit mismatch")) {
            try ExactQuantity(value: .one, unit: first).adding(ExactQuantity(value: .one, unit: other))
        }
    }

    @Test("Count unit identifiers are visible, trimmed and bounded")
    func countUnitIdentifiers() throws {
        for invalid in ["\u{200B}", " \u{200B} ", "item\u{0007}", "a\u{200B}b", String(repeating: "x", count: 257)] {
            #expect(throws: DomainValidationError.invalidValue("count unit")) { try CountUnit(identifier: invalid) }
        }
        #expect(try CountUnit(identifier: "item ") == CountUnit(identifier: "item"))
        #expect(try CountUnit(identifier: "\n item\t").identifier == "item")
        #expect(try CountUnit(identifier: String(repeating: "x", count: 256)).identifier.count == 256)
    }

    @Test("Addition and subtraction cannot erase currency or duration units")
    func incompatibleUnits() throws {
        let euro = ExactQuantity(value: .one, unit: .money(.eur))
        let dollar = ExactQuantity(value: .one, unit: .money(.usd))
        #expect(throws: DomainValidationError.currencyMismatch) { try euro.adding(dollar) }
        #expect(throws: DomainValidationError.currencyMismatch) { try euro.subtracting(dollar) }
        let month = ExactQuantity(value: .one, unit: .duration(.month))
        let day = ExactQuantity(value: .one, unit: .duration(.day))
        #expect(throws: DomainValidationError.invalidValue("numeric unit mismatch")) { try month.adding(day) }
    }
}
