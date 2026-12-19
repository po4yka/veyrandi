import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeGoalRowFigureTests {
    @Test func aGoalRowShowsTheMoneySetAsideOfItsTargetAndThePercent() throws {
        let contributions = try NativeGoalContributionTests()
        let goal = try contributions.goal()
        try contributions.assign("150", to: goal)
        let read = try contributions.fixture.read(contributions.book)
        let figures = NativeGoalAnalysis.rowFigures(read: read, cutoff: contributions.fixture.day, rates: [])
        let figure = try #require(figures[goal.goal.id])
        #expect(figure.saved == (try Money("150", currency: .eur)))
        #expect(figure.target == (try Money("600", currency: .eur)))
        #expect(figure.percent == (try ExactDecimal("25")))
        #expect(!figure.isEstimated)
    }

    @Test func aNewGoalRowStartsAtZero() throws {
        let contributions = try NativeGoalContributionTests()
        let goal = try contributions.goal()
        let read = try contributions.fixture.read(contributions.book)
        let figure = try #require(
            NativeGoalAnalysis.rowFigures(read: read, cutoff: contributions.fixture.day, rates: [])[goal.goal.id])
        #expect(figure.saved?.isZero == true)
        #expect(figure.percent == (try ExactDecimal("0")))
    }

    @Test func aGoalRowPercentRoundsDown() throws {
        let contributions = try NativeGoalContributionTests()
        let goal = try contributions.goal()
        try contributions.assign("400", to: goal)
        let read = try contributions.fixture.read(contributions.book)
        let figure = try #require(
            NativeGoalAnalysis.rowFigures(read: read, cutoff: contributions.fixture.day, rates: [])[goal.goal.id])
        #expect(figure.percent == (try ExactDecimal("66")))
    }
}
