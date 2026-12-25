#if os(iOS)
    import CoreGraphics
    import Foundation
    import Testing
    import VeyrandiCore

    @testable import VeyrandiUI

    struct NativeSubscriptionBeadsTests {
        @Test func aBeadHangsOnTheThreadBetweenItsEnds() {
            let rect = CGRect(x: 10, y: 100, width: 300, height: NativeSubscriptionThread.height)
            let start = NativeSubscriptionThreadCurve.point(0, in: rect)
            let middle = NativeSubscriptionThreadCurve.point(0.5, in: rect)
            let end = NativeSubscriptionThreadCurve.point(1, in: rect)
            #expect(start.x == rect.minX && end.x == rect.maxX && start.y == end.y)
            #expect(middle.y > start.y && middle.y <= rect.maxY)
        }

        @Test func aDayKeepsItsShareOfTheWindow() throws {
            let start = try FinancialDate(year: 2026, month: 9, day: 24)
            let scale = NativeSubscriptionTimeScale(window: try .init(start: start, end: start.adding(days: 60)))
            #expect(scale.position(start, width: 312) == NativeSubscriptionTimeScale.inset)
            #expect(scale.position(try start.adding(days: 30), width: 312) == 156)
            #expect(scale.months.map(\.month) == [10, 11])
        }

        @Test func hiddenNamesStayAndMaskTheirDigits() {
            let hidden = NativeSubscriptionNames(hidden: true, locale: Locale(identifier: "en_US"))
            #expect(hidden.name("Music 24") == "Music ••" && hidden.mark("music") == "M" && hidden.mark("1 Gym") == "•")
        }
    }
#endif
