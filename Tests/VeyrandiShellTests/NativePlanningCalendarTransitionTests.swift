#if os(iOS)
    import Testing

    @testable import VeyrandiUI

    /// The month sheet opens from the week strip with a zoom, except under Reduce Motion (DESIGN.md section 10).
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
    }
#endif
