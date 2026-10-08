import Testing

@testable import VeyrandiCore

@Suite("Obligation calendar seek")
struct ObligationCalendarSeekTests {
    @Test(arguments: [
        (7, 2, 4), (6, 2, 3), (-5, 2, -2), (-4, 2, -2), (0, 3, 0), (-1, 3, 0), (1, 3, 1), (-7, 3, -2),
    ])
    func ceilingDivisionRoundsTowardPositiveInfinity(value: Int, divisor: Int, expected: Int) {
        #expect(ObligationCalendar.ceilingDivision(value, by: divisor) == expected)
    }
}
