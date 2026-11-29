import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeLifeTimeRecordTests {
    @Test(arguments: [ComponentPurpose.fee, .retainedDeposit, .interest])
    func mixedCostUsesEveryCurrencyAndTheDirectionOfInterest(_ purpose: ComponentPurpose) throws {
        let fixture = try NativePurchaseFixture()
        let date = try fixture.day(2, 15)
        let cost = try fixture.event(.init(amount: "450", day: date))
        let foreign = try fixture.event(.init(amount: "120", day: date, purpose: purpose, currency: .usd))
        let event = try LedgerEvent(
            metadata: cost.metadata, dates: cost.dates,
            content: .init(
                components: cost.components + foreign.components, movements: cost.movements + foreign.movements))
        let settings = NativePurchaseSettings(payPerHour: try fixture.money("20"))
        let time = try #require(
            NativeLifeTime(settings: settings, jobs: [], rates: [fixture.rate(.eur, .usd, "2", on: date)]))
        let detail = try NativeLifeTimeRecord(event: event, time: time, refunds: .init(events: []))
        #expect(try detail.lines.map(\.amount) == [fixture.money("-450"), Money("-120", currency: .usd)])
        let result = try #require(detail.cost).get()
        #expect(try result.hours == ExactRational(ExactDecimal("25.5")))
        #expect(result.isMoreThanOneDay)

        let noQuote = try #require(NativeLifeTime(settings: settings, jobs: [], rates: []))
        let incomplete = try NativeLifeTimeRecord(event: event, time: noQuote, refunds: .init(events: []))
        #expect(incomplete.cost == .failure(.missingQuote(.init(source: .eur, destination: .usd), date: date)))
    }
}
