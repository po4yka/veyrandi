#if os(iOS)
    import Foundation
    import Testing

    @testable import VeyrandiUI

    struct NativePlanningCalendarTransitionTests {
        @Test func theSheetZoomsFromTheStripWhenTheStripIsTheSource() {
            #expect(NativePlanningCalendarTransition.zooms(hasSource: true, reduceMotion: false))
        }

        @Test func reduceMotionKeepsTheDefaultSheetTransition() {
            #expect(!NativePlanningCalendarTransition.zooms(hasSource: true, reduceMotion: true))
        }

        @Test func aSheetWithoutTheStripKeepsTheDefaultTransition() {
            #expect(!NativePlanningCalendarTransition.zooms(hasSource: false, reduceMotion: false))
        }

        @Test(arguments: [CGFloat(106), 181])
        func theWeekWaitsForTheOpeningToCloseAtEitherLeadHeight(height: CGFloat) {
            let travel = LumenAgendaFold(offset: 0, height: height, returning: 0).travel
            let middle = LumenAgendaFold(offset: travel * 0.5, height: height, returning: 0)
            #expect(middle.gap > 0)
            #expect(middle.opacity == 0)
            #expect(middle.compact == 0)

            let joined = LumenAgendaFold(offset: travel * 0.55, height: height, returning: 0)
            #expect(joined.gap == 0)
            #expect(joined.compact > 0 && joined.compact < 0.03)
            let shrinking = LumenAgendaFold(offset: travel * 0.72, height: height, returning: 1)
            #expect(abs(shrinking.compact - 0.5) < 0.03)
        }

        @Test func theOpeningKeepsTwoSidesLongerOnTheReturn() {
            let closing = LumenAgendaFold(offset: 39, height: 106, returning: 0)
            let opening = LumenAgendaFold(offset: 39, height: 106, returning: 1)
            #expect(closing.sideFraction == 1)
            #expect(abs(opening.sideFraction - 0.7) < 0.03)
            #expect(closing.gap == opening.gap)
        }

        @Test func scrollingPastEitherEndKeepsTheVisibleState() {
            let pastEnd = LumenAgendaFold(offset: 170, height: 106, returning: 0)
            #expect(pastEnd.compact == 1)
            #expect(pastEnd.sideFraction == 0)
            #expect(pastEnd.gap == 0)
            let pulledDown = LumenAgendaFold(offset: -10, height: 106, returning: 1)
            #expect(pulledDown.gap == 116)
            #expect(pulledDown.blur == 0)
            #expect(pulledDown.scale == 1)
            #expect(pulledDown.opacity == 1)
        }
    }
#endif
