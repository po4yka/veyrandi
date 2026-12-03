import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeFigureTests {
    private let day: FinancialDate
    private let time: NativeLifeTime

    init() throws {
        day = try FinancialDate(year: 2026, month: 3, day: 10)
        time = try #require(
            NativeLifeTime(settings: .init(payPerHour: Money("20", currency: .eur)), jobs: [], rates: nil))
    }

    @Test func aDatedFigureUsesTheEarningBasisOfItsDate() throws {
        let figure = NativeFigure(.dated(try Money("480", currency: .eur), day), as: .cost)
        let value = try #require(figure.time(in: time))
        #expect(value.unit == .hours)
        #expect(try value.number == ExactDecimal("24"))
    }

    @Test func anHoursFigureShowsTheSummedHours() throws {
        let figure = NativeFigure(.hours(ExactRational(ExactDecimal(integer: 30))), as: .change)
        #expect(try figure.time(in: time)?.number == ExactDecimal("30"))
        #expect(NativeFigure(.hours(nil), as: .change).time(in: time) == nil)
    }

    @Test func aFigureWithNoEquivalentHasNoTime() throws {
        let figure = NativeFigure(.dated(try Money("120", currency: .usd), day), as: .cost)
        #expect(figure.time(in: time) == nil)
    }

    @Test func aBlockIsInTimeOnlyWhenEachFigureIsInTime() throws {
        let limit = NativeFigure(.dated(try Money("1200", currency: .eur), day), as: .level)
        let spent = NativeFigure(.hours(ExactRational(ExactDecimal(integer: 30))), as: .cost)
        let values = try #require(NativeFigure.block([limit, spent], in: time))
        #expect(try values.map(\.number) == [ExactDecimal("2.5"), ExactDecimal("30")])
        let foreign = NativeFigure(.dated(try Money("50", currency: .usd), day), as: .cost)
        #expect(NativeFigure.block([limit, foreign, spent], in: time) == nil)
    }
}
