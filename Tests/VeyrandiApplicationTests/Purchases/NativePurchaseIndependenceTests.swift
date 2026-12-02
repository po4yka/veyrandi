import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Native purchase check financial independence delay")
struct NativePurchaseIndependenceTests {
    let fixture: NativePurchaseFixture

    init() throws { fixture = try NativePurchaseFixture() }

    private func inputs(savings: String = "100000", currency: Currency = .eur) throws -> NativeIndependenceInputs {
        try NativeIndependenceInputs(
            spending: Money("24000", currency: currency), saving: Money("20000", currency: currency),
            savings: Money(savings, currency: currency), withdrawalPercent: ExactDecimal("4"),
            realReturnPercent: ExactDecimal("0"))
    }

    private func check(
        _ price: String, repeats: NativeRepeat? = nil, inputs: NativeIndependenceInputs?
    ) throws -> NativeCheckLine<NativeIndependenceDelay> {
        let (book, _) = try fixture.book([])
        var purchases = NativePurchaseBook()
        purchases.settings.independence = inputs
        return try NativePurchaseChecks.evaluate(
            .init(price: fixture.money(price), repeats: repeats), read: fixture.entry.read(book), rates: [],
            book: purchases, today: fixture.day(10, 31), commitments: Date()
        ).independence
    }

    @Test("A one-time price delays the target of 600,000 by 0.1 years and keeps each assumption")
    func oneTime() throws {
        guard case .value(let value) = try check("2000.00", inputs: inputs()) else {
            Issue.record("delay expected")
            return
        }
        #expect(value.inputs == (try inputs()))
        #expect(value.cost == (try fixture.money("2000.00")))
        #expect(!value.yearly)
        #expect(value.delay.without.target == 600_000)
        #expect(abs(value.delay.years - 0.1) < 1e-12)
    }

    @Test("A repeated price is a yearly cost: 100.00 a month is 1,200 a year")
    func yearly() throws {
        guard case .value(let value) = try check("100.00", repeats: .monthly, inputs: inputs()) else {
            Issue.record("delay expected")
            return
        }
        #expect(value.yearly)
        #expect(value.cost == (try fixture.money("1200.00")))
        #expect(value.delay.with.target == 630_000)
    }

    @Test("No scenario, no saving left, and a price in another currency without a rate are unavailable")
    func unavailable() throws {
        #expect(try check("10.00", inputs: nil) == .unavailable(.noIndependenceInputs))
        #expect(try check("20000.00", repeats: .yearly, inputs: inputs()) == .unavailable(.independence(.noSaving)))
        let line = try check("10.00", inputs: inputs(currency: .usd))
        #expect(line.missingRate?.target == .usd)
    }

    @Test("A cost that leaves savings above the target has no delay")
    func aboveTarget() throws {
        guard case .value(let value) = try check("2000.00", inputs: inputs(savings: "650000")) else {
            Issue.record("delay expected")
            return
        }
        #expect(value.delay.years == 0)
    }

    @Test("The inputs need one currency")
    func oneCurrency() throws {
        #expect(throws: DomainValidationError.self) {
            try NativeIndependenceInputs(
                spending: Money("1", currency: .eur), saving: Money("1", currency: .usd),
                savings: Money("1", currency: .eur), withdrawalPercent: .one, realReturnPercent: .zero)
        }
    }
}
