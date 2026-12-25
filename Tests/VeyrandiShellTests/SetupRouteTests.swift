import CoreGraphics
import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiUI

struct SetupRouteTests {
    #if os(iOS)
        @Test func theCurrencySignHasNoDirectionMark() {
            #expect(Locale(identifier: "ar_AE").currencySymbol("USD", .standard) == "US$")
        }
    #endif

    @Test func theFirstBookAsksEachQuestionOnceAndEndsReady() {
        let route = SetupRoute(personal: true)
        var walked: [SetupPage] = []
        var page: SetupPage? = route.pages.first
        while let current = page {
            walked.append(current)
            page = route.next(after: current)
        }
        #expect(walked == SetupPage.allCases)
        #expect(route.progress(of: .color) == 0)
        #expect(route.progress(of: .ready) == 1)
    }

    @Test func aSecondSpaceAsksOnlyForItsAccount() {
        let route = SetupRoute(personal: false)
        #expect(route.pages == [.currency, .place, .balance])
        #expect(route.next(after: .balance) == nil)
        #expect(route.pages.allSatisfy { route.skipped($0) == nil })
    }

    @Test func aQuestionWithNoStoreIsNotAsked() {
        let route = SetupRoute(personal: true, asksRate: false, asksLife: false)
        #expect(route.pages == [.color, .currency, .place, .balance, .opened, .ready])
        #expect(route.next(after: .opened) == .ready)
    }

    @Test func skipLeavesTheWholeQuestion() {
        let route = SetupRoute(personal: true)
        #expect(route.skipped(.hour) == .country)
        #expect(SetupRoute(personal: true, asksLife: false).skipped(.hour) == .ready)
        for page in [SetupPage.country, .birth, .life] { #expect(route.skipped(page) == .ready) }
        for page in [SetupPage.color, .currency, .place, .balance, .opened, .price, .ready] {
            #expect(route.skipped(page) == nil)
        }
    }

    @Test func theSavedAccountHasNoWayBack() {
        let route = SetupRoute(personal: true)
        #expect(route.previous(before: .balance, hasPrice: false) == .place)
        for page in [SetupPage.color, .opened, .hour, .ready] {
            #expect(route.previous(before: page, hasPrice: true) == nil)
        }
        #expect(route.previous(before: .country, hasPrice: true) == .price)
        #expect(route.previous(before: .country, hasPrice: false) == .hour)
    }

    @Test(
        arguments: [
            ("20", "EUR", "30", "800"), ("17.35", "EUR", "30", "690"), ("0.01", "EUR", "0.02", "0.4"),
            ("999999.99", "EUR", "1500000", "39500000"), ("1", "JPY", "2", "40"), ("1500", "JPY", "2500", "60000"),
            ("5.125", "KWD", "8", "204"), ("0.001", "KWD", "0.002", "0.04"),
        ])
    func thePriceMovesInExactStepsInsideOneWeek(rate: String, code: String, start: String, most: String) throws {
        let currency = try #require(Currency(supportedCode: code))
        var price = try #require(SetupPrice(rate: Money(rate, currency: currency)))
        #expect(try price.amount == Money(start, currency: currency))
        price.move(toLines: 400)
        #expect(try price.amount == Money(most, currency: currency))
        let week = try price.rate.multiplied(by: ExactDecimal(integer: Int64(SetupPrice.week)))
        #expect(price.amount.amount <= week.amount)
        price.move(by: -1_000_000)
        #expect(price.amount.isPositive)
        price.move(by: 1)
        price.move(by: -1)
        #expect(price.hours == (try ExactRational(numerator: price.amount.amount, denominator: price.rate.amount)))
    }

    @Test func aRateThatIsNotPositiveHasNoPrice() throws {
        #expect(try SetupPrice(rate: Money("0", currency: .eur)) == nil)
    }
}

struct SetupWeaveTests {
    private static let poses: [WeavePose] =
        WeaveCurve.allCases.map(WeavePose.account) + [
            .ribbons(-1), .ribbons(2), .rosette(""), .rosette("EUR"), .level(0), .level(1), .knot, .week(6.25), .ground,
            .life(lived: 34, median: 81), .current,
        ]

    @Test(arguments: poses)
    func eachPoseHasTheSamePointsSoThatTheThreadsCanMove(pose: WeavePose) {
        for size in [CGSize(width: 320, height: 120), CGSize(width: 1032, height: 700)] {
            let weave = Weave(pose: pose, size: size)
            for index in 0..<Weave.threads {
                let points = weave.thread(index).points
                #expect(points.count == Weave.samples)
                #expect(points.allSatisfy { $0.x.isFinite && $0.y.isFinite })
            }
        }
    }

    @Test func eachCurrencyHasItsOwnRosette() {
        let figures = Set(Currency.supportedCodes.compactMap(WeaveRosette.init(code:)))
        #expect(figures.count == Currency.supportedCodes.count)
    }

    @Test(arguments: [["USD", "CAD"], ["AUD", "MXN", "ARS"], ["EUR", "GEL", "RUB", "USD"]])
    func currenciesThatStandTogetherHaveDifferentOutlines(codes: [String]) {
        #expect(Set(codes.compactMap { WeaveRosette(code: $0)?.lobes }).count == codes.count)
    }

    @Test func eachRosetteIsClosedAndLeavesRoomForTheSign() {
        for code in Currency.supportedCodes {
            let weave = Weave(pose: .rosette(code), size: CGSize(width: 100, height: 100))
            for points in (0..<Weave.threads).map({ weave.thread($0).points }) {
                let ends = hypot(points[0].x - points[180].x, points[0].y - points[180].y)
                let radii = points.map { hypot($0.x - 50, $0.y - 50) }
                #expect(ends < 1e-6, "\(code)")
                #expect(radii.allSatisfy { (24...50).contains($0) }, "\(code)")
            }
        }
    }

    @Test(arguments: [0, 0.5, 6.25, 40])
    func theLitLinesOfTheWeekAreTheHours(hours: Double) {
        let weave = Weave(pose: .week(hours), size: CGSize(width: 390, height: 420))
        let lit = (0..<Weave.threads).reduce(0) { $0 + weave.thread($1).lit.upperBound }
        #expect(abs(lit - hours) < 1e-9)
    }

    @Test func theStitchesOfALifeAreTheYears() {
        let weave = Weave(pose: .life(lived: 34, median: 81), size: CGSize(width: 390, height: 420))
        let rows = stride(from: 0, to: Weave.threads, by: 4).map(weave.thread)
        #expect(abs(rows.reduce(0) { $0 + $1.solid.upperBound } * 10 - 34) < 1e-9)
        #expect(abs(rows.reduce(0) { $0 + $1.lit.upperBound - $1.lit.lowerBound } * 10 - 47) < 1e-9)
    }
}
